import SwiftUI

struct TravelsView: View {
    @StateObject private var viewModel: TravelsViewModel
    let onShowMap: (TravelSelection) -> Void

    init(
        viewModel: TravelsViewModel,
        onShowMap: @escaping (TravelSelection) -> Void
    ) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.onShowMap = onShowMap
    }

    var body: some View {
        List {
            Section("Selection") {
                selectionRow(
                    title: "All",
                    subtitle: "Select all travels",
                    selected: viewModel.isAllSelected
                ) {
                    viewModel.toggleAllSelection()
                }
            }

            Section("Travels") {
                ForEach(viewModel.travels) { travel in
                    selectionRow(
                        title: travel.title,
                        subtitle: travelSubtitle(travel),
                        selected: viewModel.isSelected(travel)
                    ) {
                        viewModel.toggleSelection(for: travel)
                    }
                }
            }
        }
        .overlay {
            if viewModel.isLoading {
                ProgressView("Loading travels...")
            }
        }
        .task {
            await viewModel.load()
        }
        .navigationTitle("Travels")
        .safeAreaInset(edge: .bottom) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Selected: \(viewModel.selectedCount)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                if let message = viewModel.selectionValidationMessage {
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }

                Button("Show Map") {
                    if let selection = viewModel.makeSelection() {
                        onShowMap(selection)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(!viewModel.canShowMap || viewModel.isLoading)
            }
            .padding()
            .background(.ultraThinMaterial)
        }
        .alert("Failed to load travels", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { newValue in
                if !newValue {
                    viewModel.errorMessage = nil
                }
            }
        )) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage ?? "Unknown error")
        }
    }

    private func selectionRow(
        title: String,
        subtitle: String,
        selected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(selected ? .blue : .secondary)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func travelSubtitle(_ travel: Travel) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return "\(formatter.string(from: travel.from)) - \(formatter.string(from: travel.to))"
    }
}
