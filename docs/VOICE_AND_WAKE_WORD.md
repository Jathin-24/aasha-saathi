# Voice conversation mode and wake words

The Home screen now has a **Start Conversation** button. While it is active, Aasha Saathi listens for one utterance, processes it, speaks the answer, and then listens for the next utterance. Tap **Stop Conversation** to end the session. This mode is intended for a foreground app session; keep the app open and the screen active during the demo.

This is not a true always-on wake word. It does not listen in the background, does not run an Android foreground service, and does not detect a phrase such as “Hey Aasha” while the app is closed or another app is in front.

A production wake-word feature needs a dedicated hotword engine, native Android foreground-service implementation, microphone permission and persistent notification, battery controls, privacy disclosure/consent, lifecycle handling, and device testing. Do not advertise background wake-word support until that separate work is implemented and verified.

Speech recognition and text-to-speech are provided by the current voice-provider chain (Gnani proxy when configured, then device services, then demo fallback). Language availability and recognition quality depend on the device, installed speech services, network, and provider configuration.
