import AVFoundation
import Flutter
import UIKit

/// The sound on the tape. Read by the audio thread, so it is only swapped
/// while the engine is stopped.
private final class Sound {
  var samples: [Float] = []
}

/// Plays the tape at whatever speed and direction it moves, and records.
final class Deck: NSObject, AVAudioRecorderDelegate {
  private static let rate = 22050.0
  private let engine = AVAudioEngine()
  private let sound = Sound()
  // Written by the app, read by the audio thread: where, how fast, a move count.
  private let wish = UnsafeMutablePointer<Double>.allocate(capacity: 3)
  private var recorder: AVAudioRecorder?
  private var asked = 0
  private let session = AVAudioSession.sharedInstance()

  private static let folder: URL = {
    let f = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
      .appendingPathComponent("clips")
    try? FileManager.default.createDirectory(at: f, withIntermediateDirectories: true)
    return f
  }()

  override init() {
    super.init()
    wish.initialize(repeating: 0, count: 3)
    guard let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1) else {
      return
    }
    let wish = self.wish, sound = self.sound
    var at = 0.0, speed = 0.0, gain = 0.0, seen = 0.0, low: Float = 0
    var seed: UInt32 = 7
    let node = AVAudioSourceNode(format: format) { _, _, frames, list in
      let out = UnsafeMutableAudioBufferListPointer(list)[0].mData!
        .assumingMemoryBound(to: Float.self)
      if wish[2] != seen {
        seen = wish[2]
        // Small gaps close by themselves; a jump is only for big ones.
        if abs(wish[0] - at) > 0.25 { at = wish[0] }
      }
      let pull = wish[1] == 0 ? 0 : max(-0.3, min(0.3, (wish[0] - at) * 1.5))
      let goal = wish[1] + pull
      sound.samples.withUnsafeBufferPointer { tape in
        for i in 0..<Int(frames) {
          speed += (goal - speed) * 0.0012
          gain += (min(1, abs(speed) * 5) / (1 + max(0, abs(speed) - 3) * 0.12) - gain) * 0.002
          at += speed / 44100
          let x = at * Deck.rate
          let a = Int(x.rounded(.down)), f = Float(x - x.rounded(.down))
          let now = a >= 0 && a < tape.count ? tape[a] : 0
          let next = a >= -1 && a + 1 < tape.count ? tape[a + 1] : 0
          seed = seed &* 1_664_525 &+ 1_013_904_223
          let noise = Float(seed >> 8) / Float(1 << 24) * 2 - 1
          low += (noise - low) * 0.2
          let hiss = low * Float(0.006 + 0.01 * min(4, abs(speed)))
          out[i] = (now * (1 - f) + next * f + hiss) * Float(gain) * 0.8
        }
      }
      return noErr
    }
    engine.attach(node)
    engine.connect(node, to: engine.mainMixerNode, format: format)
  }

  func connect(_ messenger: FlutterBinaryMessenger) {
    FlutterMethodChannel(name: "rewind/tape", binaryMessenger: messenger)
      .setMethodCallHandler { [weak self] call, result in
        guard let self else { return result(nil) }
        switch call.method {
        case "move":
          if let a = call.arguments as? [Double], a.count == 2 { self.move(to: a[0], speed: a[1]) }
          result(nil)
        case "load":
          self.load(call.arguments as? [[String: Any]] ?? [], result)
        case "record":
          self.record(call.arguments as? String ?? "", result)
        case "level":
          self.recorder?.updateMeters()
          result(Double(self.recorder?.averagePower(forChannel: 0) ?? -60))
        case "stop":
          result(self.stop())
        case "delete":
          for name in call.arguments as? [String] ?? [] {
            try? FileManager.default.removeItem(at: Self.folder.appendingPathComponent(name))
          }
          result(nil)
        case "settings":
          if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
          }
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
  }

  private func move(to at: Double, speed: Double) {
    wish[0] = at
    wish[1] = speed
    wish[2] += 1
    // A phone call or new headphones stop the engine.
    if speed != 0, recorder == nil, !engine.isRunning { try? engine.start() }
  }

  /// Puts the clips on the tape one after another, each exactly as long as asked.
  private func load(_ list: [[String: Any]], _ result: @escaping FlutterResult) {
    asked += 1
    let turn = asked
    let tune = Bundle.main.url(
      forResource: FlutterDartProject.lookupKey(forAsset: "sounds/tune.wav"), withExtension: nil)
    DispatchQueue.global(qos: .userInitiated).async {
      var all: [Float] = []
      var missing = 0
      for item in list {
        let name = item["file"] as? String ?? ""
        let count = Int((item["seconds"] as? Double ?? 0) * Self.rate)
        let isTune = name.hasPrefix("tune")
        let url = isTune ? tune : Self.folder.appendingPathComponent(name)
        var clip = url.flatMap(Self.read) ?? []
        if clip.isEmpty { missing += 1 }
        if isTune, !clip.isEmpty {
          let from = (Int(name.dropFirst(5)) ?? 0) * clip.count / 8 % clip.count
          clip = (0..<count).map { clip[(from + $0) % clip.count] }
        }
        all += clip.prefix(count)
        all += [Float](repeating: 0, count: max(0, count - clip.count))
      }
      DispatchQueue.main.async {
        // A newer tape was put in meanwhile.
        guard turn == self.asked else { return result(missing) }
        self.engine.stop()
        self.sound.samples = all
        if self.recorder == nil {
          // The tune stays quiet on a muted phone; your own voice does not.
          let mine = list.contains { !($0["file"] as? String ?? "").hasPrefix("tune") }
          try? self.session.setCategory(mine ? .playback : .ambient)
        }
        result(missing)
      }
    }
  }

  private static func read(_ url: URL) -> [Float]? {
    guard let file = try? AVAudioFile(forReading: url), file.length > 0,
      let b = AVAudioPCMBuffer(
        pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
      (try? file.read(into: b)) != nil, let d = b.floatChannelData?[0]
    else { return nil }
    return Array(UnsafeBufferPointer(start: d, count: Int(b.frameLength)))
  }

  // MARK: recording

  private func record(_ name: String, _ result: @escaping FlutterResult) {
    let go: (Bool) -> Void = { ok in
      DispatchQueue.main.async { result(ok ? (self.begin(name) ? "on" : "failed") : "denied") }
    }
    if #available(iOS 17, *) {
      AVAudioApplication.requestRecordPermission(completionHandler: go)
    } else {
      session.requestRecordPermission(go)
    }
  }

  private func begin(_ name: String) -> Bool {
    engine.stop()
    do {
      try session.setCategory(
        .playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothHFP])
      try session.setActive(true)
      let r = try AVAudioRecorder(
        url: Self.folder.appendingPathComponent(name),
        settings: [
          AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: Self.rate,
          AVNumberOfChannelsKey: 1, AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
        ])
      r.isMeteringEnabled = true
      guard r.record() else { return false }
      recorder = r
      return true
    } catch {
      return false
    }
  }

  /// The length of what was recorded, in seconds.
  private func stop() -> Double {
    guard let r = recorder else { return 0 }
    r.stop()
    recorder = nil
    try? session.setCategory(.playback)
    guard let f = try? AVAudioFile(forReading: r.url) else { return 0 }
    return Double(f.length) / f.processingFormat.sampleRate
  }

  deinit {
    engine.stop()
    wish.deallocate()
  }
}
