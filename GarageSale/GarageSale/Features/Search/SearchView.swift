import SwiftUI

struct SearchView: View {
    @StateObject private var viewModel: SearchViewModel
    @FocusState private var isContextFieldFocused: Bool

    init(viewModel: SearchViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    switch viewModel.screenState {
                    case .chooseSource:
                        chooseSourceContent
                    case .context:
                        contextContent
                    }
                }
                .padding()
            }
            .navigationTitle("Garage Scanner")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    if viewModel.screenState == .context {
                        Button("Reset") {
                            viewModel.resetSearch()
                        }
                    }
                }
            }
            .sheet(item: $viewModel.activePickerSource) { source in
                ImagePickerView(
                    sourceType: source.sourceType,
                    onImagePicked: { image in
                        viewModel.handleCapturedImage(image)
                    },
                    onCancel: {
                        viewModel.dismissPicker()
                    }
                )
                .ignoresSafeArea()
            }
        }
    }

    private var chooseSourceContent: some View {
        VStack(spacing: 20) {
            Text("How would you like to add an item?")
                .font(.title3.weight(.semibold))
                .frame(maxWidth: .infinity, alignment: .leading)

            sourceButton(title: "Take a photo", systemImage: "camera", action: viewModel.openCamera)

            sourceButton(title: "Upload from library", systemImage: "photo.on.rectangle", action: viewModel.openPhotoLibrary)

            Text("Your photo stays on device until you send it for valuation.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            if let error = viewModel.errorMessage {
                errorBanner(message: error)
            }
        }
    }

    private var contextContent: some View {
        VStack(alignment: .leading, spacing: 20) {
            if let image = viewModel.capturedImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 260)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                    )
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("Add optional context")
                    .font(.headline)
                Text("Highlight brand, model, year, condition, or anything else that will sharpen the lookup.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            TextField("e.g. 2017 Nintendo Switch Neon", text: $viewModel.queryDescription, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .focused($isContextFieldFocused)
                .lineLimit(1...3)

            searchButton

            statusSection

            if !viewModel.results.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Comparable listings")
                        .font(.headline)
                    ForEach(viewModel.results) { result in
                        ValuationRow(result: result)
                    }
                }
            }
        }
    }

    private var searchButton: some View {
        let hasContext = viewModel.hasContextInput
        return Button {
            isContextFieldFocused = false
            viewModel.search()
        } label: {
            Text(hasContext ? "Search with context" : "Search without context")
                .font(.headline)
                .padding(.vertical, 14)
                .frame(maxWidth: .infinity)
                .background(buttonBackground(isEmphasized: hasContext))
                .foregroundStyle(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .shadow(color: hasContext ? Color.accentColor.opacity(0.45) : .clear, radius: hasContext ? 14 : 0, y: hasContext ? 6 : 0)
        }
        .disabled(viewModel.capturedImage == nil || viewModel.isLoading)
        .animation(.easeInOut(duration: 0.2), value: hasContext)
    }

    @ViewBuilder
    private func buttonBackground(isEmphasized: Bool) -> some View {
        if isEmphasized {
            LinearGradient(
                colors: [Color.accentColor, Color.pink.opacity(0.85)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            Color.accentColor
        }
    }

    @ViewBuilder
    private var statusSection: some View {
        if viewModel.isLoading {
            HStack(spacing: 12) {
                ProgressView()
                Text("Looking up comparable listings…")
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else if let error = viewModel.errorMessage {
            errorBanner(message: error)
        } else if viewModel.hasInitiatedSearch && viewModel.results.isEmpty {
            infoBanner(
                title: "No matches yet",
                systemImage: "questionmark.circle",
                message: "Try adjusting your context or capture a clearer photo to refine the results."
            )
        }
    }

    private func sourceButton(title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
    }

    private func errorBanner(message: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.yellow)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.primary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.red.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func infoBanner(title: String, systemImage: String, message: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: systemImage)
                .font(.system(size: 36))
                .foregroundStyle(.secondary)
            Text(title)
                .font(.headline)
            Text(message)
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct ValuationRow: View {
    let result: ValuationResult

    private var titleColor: Color {
        result.listingType == .sold ? .green : .primary
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(result.title)
                    .font(.headline)
                    .foregroundColor(titleColor)
                if result.listingType == .sold {
                    Text("Sold")
                        .font(.caption.smallCaps())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.green.opacity(0.15))
                        .clipShape(Capsule())
                } else {
                    Text("Active")
                        .font(.caption.smallCaps())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.15))
                        .clipShape(Capsule())
                }
            }

            if let subtitle = result.subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if let priceText = result.formattedPrice {
                Text(priceText)
                    .font(.title3.weight(.semibold))
            }

            HStack(spacing: 4) {
                if let soldDate = result.soldDate {
                    Text("Closed \(soldDate.formatted(date: .abbreviated, time: .omitted))")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("via \(result.source)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if let url = result.listingURL {
                Link(destination: url) {
                    Label("View listing", systemImage: "arrow.up.right.square")
                        .font(.subheadline)
                }
            }

            Divider()
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.secondarySystemBackground))
        )
    }
}

#Preview {
    NavigationStack {
        SearchView(viewModel: SearchViewModel(
            valuationService: ValuationService(configuration: .mock),
            supabaseService: nil,
            authService: SupabaseAuthService(userDefaults: UserDefaults()),
            historyStore: SearchHistoryStore(userDefaults: UserDefaults(suiteName: "GarageSale.SearchPreview")!)
        ))
    }
}
