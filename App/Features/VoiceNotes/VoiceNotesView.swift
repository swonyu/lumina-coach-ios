import SwiftUI
import AVFoundation
import Speech

struct VoiceNotesView: View {
    @Environment(LuminaViewModel.self) private var viewModel
    @State private var isRecording = false
    @State private var transcribedText = ""
    @State private var audioRecorder: AVAudioRecorder?
    @State private var recognitionTask: SFSpeechRecognitionTask?
    @State private var awaitingPermission = false
    @State private var visible = false
    @State private var recordingURL: URL?
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Voice Notes to Coach")
                    .font(.largeTitle.bold())
                    .padding(.horizontal)

                GlassCard {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Talk to your coach")
                            .font(.headline)

                        Text("Record a short note. Review the on-device transcript before choosing Send to Coach.")
                            .foregroundStyle(.white.opacity(0.85))

                        Button {
                            if isRecording {
                                stopRecording()
                            } else {
                                requestMicrophonePermission()
                            }
                        } label: {
                            HStack {
                                Image(systemName: isRecording ? "stop.circle.fill" : "mic.circle.fill")
                                    .font(.largeTitle)
                                Text(isRecording ? "Stop Recording" : "Record Voice Note")
                                    .font(.headline)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(isRecording ? Color.red.opacity(0.2) : Color.blue.opacity(0.2))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                        .disabled(awaitingPermission)
                    }
                }
                .padding(.horizontal)

                if !transcribedText.isEmpty {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("What you said:")
                                .font(.headline)

                            Text(transcribedText)
                                .foregroundStyle(.white.opacity(0.9))

                            Button("Send to Coach") {
                                sendToCoach()
                            }
                            .buttonStyle(.borderedProminent)
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.horizontal)
                }

                if let error = errorMessage {
                    Text(error)
                        .foregroundStyle(.red)
                        .padding(.horizontal)
                }

                GlassCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("How this helps the coach")
                            .font(.headline)
                        Text("Sending saves the text in local coach memory. The recording is temporary.")
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .glassBackground()
        .navigationTitle("Voice Notes")
        .onAppear { visible = true }
        .onDisappear {
            visible = false
            discardRecording()
        }
    }

    private func discardRecording() {
        recognitionTask?.cancel()
        recognitionTask = nil
        if audioRecorder != nil {
            audioRecorder?.stop()
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
        audioRecorder = nil
        isRecording = false
        if let url = recordingURL {
            try? FileManager.default.removeItem(at: url)
            recordingURL = nil
        }
    }

    private func requestMicrophonePermission() {
        guard !awaitingPermission, !isRecording else { return }
        awaitingPermission = true
        Task { @MainActor in
            defer { awaitingPermission = false }
            guard await AVAudioApplication.requestRecordPermission(), visible else {
                errorMessage = "Recording requires microphone permission."
                return
            }
            let status = await withCheckedContinuation { continuation in
                SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
            }
            guard visible, status == .authorized, SFSpeechRecognizer()?.supportsOnDeviceRecognition == true else {
                errorMessage = "On-device transcription needs speech permission and a supported language."
                return
            }
            discardRecording()
            startRecording()
        }
    }

    private func startRecording() {
        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setCategory(.playAndRecord, mode: .default)
            try audioSession.setActive(true)

            let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathExtension("m4a")
            recordingURL = url

            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 12000,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]

            audioRecorder = try AVAudioRecorder(url: url, settings: settings)
            guard audioRecorder?.record() == true else {
                discardRecording()
                errorMessage = "Unable to record."
                return
            }
            isRecording = true
            transcribedText = ""
            errorMessage = nil
        } catch {
            discardRecording()
            try? audioSession.setActive(false, options: .notifyOthersOnDeactivation)
            errorMessage = "Unable to record."
        }
    }

    private func stopRecording() {
        audioRecorder?.stop()
        isRecording = false

        guard let url = recordingURL else { return }

        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        audioRecorder = nil
        guard let recognizer = SFSpeechRecognizer(), recognizer.supportsOnDeviceRecognition else {
            errorMessage = "On-device transcription unavailable."
            discardRecording()
            return
        }
        let request = SFSpeechURLRecognitionRequest(url: url)
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = false
        recognitionTask = recognizer.recognitionTask(with: request) { result, error in
            Task { @MainActor in
                guard visible, recordingURL == url else { return }
                if let result, result.isFinal {
                    transcribedText = result.bestTranscription.formattedString
                    discardRecording()
                } else if error != nil {
                    errorMessage = "On-device transcription failed."
                    discardRecording()
                }
            }
        }
    }

    private func sendToCoach() {
        guard !transcribedText.isEmpty else { return }

        // Rich memory entry
        viewModel.saveCoachMemoryEntry(type: .reflection, content: "Voice note from user: \(transcribedText)")

        // Send as a pending message that RealAIChatView will pick up and respond to
        viewModel.pendingVoiceMessage = transcribedText

        transcribedText = ""

        // Show helpful guidance
        // In a full app this would deep-link to the Coach tab
    }
}
