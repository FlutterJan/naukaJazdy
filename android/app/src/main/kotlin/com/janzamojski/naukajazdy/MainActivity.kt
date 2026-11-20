package com.janzamojski.naukajazdy

import android.os.Bundle
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale
import java.util.UUID

class MainActivity : FlutterActivity() {
  private var textToSpeech: TextToSpeech? = null
  private var ttsReady = false
  private var ttsChannel: MethodChannel? = null
  private var pendingText: String? = null
  private var pendingLocaleTag: String? = null
  private var activeUtteranceId: String? = null

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    val channel = MethodChannel(
      flutterEngine.dartExecutor.binaryMessenger,
      "nauka_jazdy/tts"
    )
    ttsChannel = channel

    ensureTtsInitialized()

    channel.setMethodCallHandler { call, result ->
      when (call.method) {
        "speak" -> {
          val rawText = call.argument<String>("text") ?: ""
          val text = rawText.trim()
          if (text.isEmpty()) {
            result.success(false)
            return@setMethodCallHandler
          }
          val localeTag = call.argument<String>("language") ?: "pl-PL"
          speakText(text, localeTag)
          result.success(true)
        }

        "stop" -> {
          pendingText = null
          pendingLocaleTag = null
          activeUtteranceId = null
          textToSpeech?.stop()
          result.success(true)
        }

        else -> result.notImplemented()
      }
    }
  }

  private fun ensureTtsInitialized() {
    if (textToSpeech != null) return
    textToSpeech = TextToSpeech(this) { status ->
      if (status == TextToSpeech.SUCCESS) {
        ttsReady = true
        textToSpeech?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
          override fun onStart(utteranceId: String?) {}

          override fun onDone(utteranceId: String?) {
            runOnUiThread {
              if (utteranceId != null && utteranceId == activeUtteranceId) {
                activeUtteranceId = null
                ttsChannel?.invokeMethod("onCompleted", null)
              }
            }
          }

          @Deprecated("Deprecated in Java")
          override fun onError(utteranceId: String?) {
            runOnUiThread {
              if (utteranceId != null && utteranceId == activeUtteranceId) {
                activeUtteranceId = null
                ttsChannel?.invokeMethod("onError", null)
              }
            }
          }

          override fun onError(utteranceId: String?, errorCode: Int) {
            runOnUiThread {
              if (utteranceId != null && utteranceId == activeUtteranceId) {
                activeUtteranceId = null
                ttsChannel?.invokeMethod("onError", null)
              }
            }
          }
        })
        val queuedText = pendingText
        val queuedLang = pendingLocaleTag ?: "pl-PL"
        if (!queuedText.isNullOrEmpty()) {
          pendingText = null
          pendingLocaleTag = null
          speakText(queuedText, queuedLang)
        }
      }
    }
  }

  private fun speakText(text: String, localeTag: String) {
    val tts = textToSpeech
    if (tts == null || !ttsReady) {
      pendingText = text
      pendingLocaleTag = localeTag
      ensureTtsInitialized()
      return
    }
    val locale = Locale.forLanguageTag(localeTag)
    val availability = tts.isLanguageAvailable(locale)
    if (availability >= TextToSpeech.LANG_AVAILABLE) {
      tts.language = locale
    } else {
      tts.language = Locale.forLanguageTag(localeTag.substringBefore('-'))
    }
    tts.setSpeechRate(0.95f)
    val utteranceId = UUID.randomUUID().toString()
    activeUtteranceId = utteranceId
    val params = Bundle().apply {
      putString(TextToSpeech.Engine.KEY_PARAM_UTTERANCE_ID, utteranceId)
    }
    tts.speak(text, TextToSpeech.QUEUE_FLUSH, params, utteranceId)
  }

  override fun onDestroy() {
    textToSpeech?.stop()
    textToSpeech?.shutdown()
    textToSpeech = null
    ttsReady = false
    super.onDestroy()
  }
}

