import AVFoundation
import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, AVSpeechSynthesizerDelegate {
  private let ttsSynthesizer = AVSpeechSynthesizer()
  private var ttsChannel: FlutterMethodChannel?
  private var activeUtterance: AVSpeechUtterance?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    ttsSynthesizer.delegate = self
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "nauka_jazdy/tts",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    ttsChannel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handleTtsMethodCall(call, result: result)
    }
  }

  private func handleTtsMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "speak":
      guard let args = call.arguments as? [String: Any],
            let rawText = args["text"] as? String else {
        result(FlutterError(code: "INVALID_ARGS", message: "Missing text", details: nil))
        return
      }
      let text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
      if text.isEmpty {
        result(false)
        return
      }
      let language = (args["language"] as? String) ?? "pl-PL"

      do {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try session.setActive(true)
      } catch {
        // Nie przerywamy syntezy, jeśli konfiguracja sesji nie jest wspierana (np. symulator).
      }

      activeUtterance = nil
      if ttsSynthesizer.isSpeaking {
        ttsSynthesizer.stopSpeaking(at: .immediate)
      }

      let utterance = AVSpeechUtterance(string: text)
      utterance.voice = AVSpeechSynthesisVoice(language: language)
        ?? AVSpeechSynthesisVoice(language: String(language.prefix(2)))
      utterance.rate = AVSpeechUtteranceDefaultSpeechRate
      utterance.pitchMultiplier = 1.0
      activeUtterance = utterance
      ttsSynthesizer.speak(utterance)
      result(true)

    case "stop":
      activeUtterance = nil
      if ttsSynthesizer.isSpeaking {
        ttsSynthesizer.stopSpeaking(at: .immediate)
      }
      result(true)

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  func speechSynthesizer(
    _ synthesizer: AVSpeechSynthesizer,
    didFinish utterance: AVSpeechUtterance
  ) {
    DispatchQueue.main.async { [weak self] in
      guard let self, self.activeUtterance === utterance else { return }
      self.activeUtterance = nil
      self.ttsChannel?.invokeMethod("onCompleted", arguments: nil)
    }
  }

  func speechSynthesizer(
    _ synthesizer: AVSpeechSynthesizer,
    didCancel utterance: AVSpeechUtterance
  ) {
    DispatchQueue.main.async { [weak self] in
      guard let self, self.activeUtterance === utterance else { return }
      self.activeUtterance = nil
      self.ttsChannel?.invokeMethod("onCancelled", arguments: nil)
    }
  }
}
