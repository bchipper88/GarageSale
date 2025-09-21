import SwiftUI

struct HistoryView: View {
    @ObservedObject var historyStore: SearchHistoryStore

    var body: some View {
        NavigationStack {
            Group {
                if historyStore.records.isEmpty {
                    unavailableView(
                        title: "No history yet",
                        systemImage: "clock.arrow.circlepath",
                        message: "Your previous lookups will show up here."
                    )
                } else {
                    List {
                        ForEach(historyStore.records) { record in
                            NavigationLink(value: record) {
                                HistoryRow(record: record)
                            }
                        }
                        .onDelete(perform: historyStore.remove)
                    }
                }
            }
            .navigationTitle("History")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if !historyStore.records.isEmpty {
                        Button("Clear All", role: .destructive) {
                            historyStore.clear()
                        }
                    }
                    EditButton()
                }
            }
            .navigationDestination(for: SearchRecord.self) { record in
                HistoryDetailView(record: record)
            }
        }
    }

    @ViewBuilder
    private func unavailableView(title: String, systemImage: String, message: String) -> some View {
        if #available(iOS 17.0, *) {
            ContentUnavailableView(title, systemImage: systemImage, description: Text(message))
        } else {
            VStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.system(size: 40))
                    .foregroundStyle(.secondary)
                Text(title)
                    .font(.headline)
                Text(message)
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
}

private struct HistoryRow: View {
    let record: SearchRecord

    var body: some View {
        HStack(spacing: 12) {
            if let image = record.thumbnailImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 56, height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Color.primary.opacity(0.1), lineWidth: 1)
                    )
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.secondary.opacity(0.1))
                        .frame(width: 56, height: 56)
                    Image(systemName: "photo")
                        .foregroundStyle(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(record.queryDescription)
                    .font(.headline)
                    .lineLimit(1)
                Text(record.createdAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text("\(record.results.count)")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

private struct HistoryDetailView: View {
    let record: SearchRecord

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let image = record.thumbnailImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }

                Text(record.queryDescription)
                    .font(.title2.weight(.semibold))

                Text("Searched on \(record.createdAt.formatted(date: .long, time: .shortened))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                VStack(spacing: 12) {
                    ForEach(record.results) { result in
                        ValuationRow(result: result)
                    }
                }
            }
            .padding()
        }
        .navigationTitle("Details")
    }
}

#Preview {
    let previewDefaults = UserDefaults(suiteName: "GarageSale.HistoryPreview")!
    previewDefaults.removePersistentDomain(forName: "GarageSale.HistoryPreview")
    let store = SearchHistoryStore(userDefaults: previewDefaults)
    store.addRecord(image: nil, description: "Nintendo Switch", results: [.sampleActive, .sampleSold])
    return HistoryView(historyStore: store)
}
