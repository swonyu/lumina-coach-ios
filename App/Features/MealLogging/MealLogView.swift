import SwiftUI
import SwiftData
import PhotosUI

struct MealLogView: View {
    @Environment(LuminaViewModel.self) private var viewModel
    @Environment(\.modelContext) private var modelContext
    @State private var draft = MealDraft()
    @State private var showingSuccess = false
    @State private var showingSaveError = false
    @State private var showingFeedbackError = false
    @State private var selectedPhotoItem: PhotosPickerItem?

    @Query(sort: \MealLog.date, order: .reverse) private var recentMeals: [MealLog]

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text(L("meal.log_title"))
                    .font(.largeTitle.bold())

                GlassCard {
                    TextField(L("meal.what_did_you_eat"), text: $draft.name)
                        .textFieldStyle(.roundedBorder)
                    Stepper(L("meal.calories_label", Int(draft.calories)), value: $draft.calories, in: 0...2000, step: 10)
                    Stepper(L("meal.protein_label", Int(draft.protein)), value: $draft.protein, in: 0...200, step: 5)

                    PhotosPicker(selection: Binding(get: { selectedPhotoItem }, set: selectPhoto), matching: .images) {
                        HStack {
                            if draft.photo.requestID != nil {
                                ProgressView()
                                Text(L("meal.photo_loading"))
                            } else {
                                Image(systemName: draft.photo.data != nil ? "photo.fill" : "photo")
                                Text(L(draft.photo.data != nil ? "meal.photo_selected" : "meal.add_photo"))
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(8)
                        .background(.white.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .task(id: draft.photo.requestID) { [id = draft.photo.requestID, item = selectedPhotoItem] in
                        guard let id, let item else { return }
                        let data = try? await item.loadTransferable(type: Data.self)
                        guard !Task.isCancelled, id == draft.photo.requestID else { return }
                        draft.photo.finish(id, with: data.flatMap { UIImage(data: $0) == nil ? nil : $0 })
                    }

                    if !draft.photo.canSave {
                        VStack(spacing: 12) {
                            if draft.photo == .failed {
                                Text(L("meal.photo_failed"))
                                Button(L("meal.photo_retry")) { selectPhoto(selectedPhotoItem) }
                            }
                            Button(L("meal.photo_skip")) { selectPhoto(nil) }
                        }
                        .font(.subheadline)
                    }

                    if let data = draft.photo.data, let uiImage = UIImage(data: data) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .frame(height: 120)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }

                GlassButton(title: L("meal.save_button"), isProminent: true, action: {
                    saveMeal()
                })
                .disabled(!draft.photo.canSave)
                .opacity(draft.photo.canSave ? 1 : 0.5)

                if showingFeedbackError {
                    Text(L("meal.feedback_save_failed"))
                        .font(.caption)
                }

                if recentMeals.isEmpty {
                    Text(L("meal.empty_state"))
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                        .padding(.top, 4)
                } else {
                    GlassCard {
                        Text(L("meal.recent_label"))
                            .font(.headline)
                        ForEach(recentMeals.prefix(3)) { meal in
                            HStack {
                                Text(meal.mealName)
                                Spacer()
                                if let cals = meal.calories {
                                    Text(L("meal.recent_calories", Int(cals)))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                if meal.photoData != nil {
                                    Image(systemName: "photo")
                                        .font(.caption)
                                }
                            }
                            .font(.subheadline)
                        }
                    }
                }
            }
            .padding()
        }
        .glassBackground()
        .navigationTitle(L("tab.nutrition"))
        .withAppLanguage()
        .alert(L("meal.logged_alert_title"), isPresented: $showingSuccess) {
            Button(L("general.ok")) { }
        }
        .alert(L("meal.save_failed"), isPresented: $showingSaveError) {
            Button(L("general.ok")) { }
        }
    }

    private func selectPhoto(_ item: PhotosPickerItem?) {
        // Invalidate the previous bytes as soon as the picker updates its binding.
        selectedPhotoItem = item
        if item == nil {
            draft.photo = .none
        } else {
            draft.photo.beginLoading()
        }
    }

    private func saveMeal() {
        do {
            guard let meal = try draft.save(in: modelContext.container) else { return }
            selectedPhotoItem = nil
            showingSuccess = true

            showingFeedbackError = false
            if meal.photoData != nil {
                Task {
                    do {
                        try await viewModel.analyzeMealPhoto(mealLog: meal)
                    } catch {
                        showingFeedbackError = true
                    }
                }
            }
        } catch {
            showingSaveError = true
        }
    }
}
