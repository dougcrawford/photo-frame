import SwiftUI
import Photos

// MARK: - SettingsView

struct SettingsView: View {

    @StateObject private var viewModel = SettingsViewModel()
    var onDone: () -> Void

    // Explicit focus management so the keyboard reliably appears on tap
    private enum Field { case fixedInterval, randomMin, randomMax }
    @FocusState private var focusedField: Field?

    var body: some View {
        NavigationStack {
            Form {
                albumSection
                intervalSection
                blackoutSection
                displaySection
                versionFooter
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        viewModel.saveSettings()
                        onDone()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .task { await viewModel.loadAlbums() }
    }

    // MARK: - Album Section

    @ViewBuilder
    private var albumSection: some View {
        Section("Album") {
            switch viewModel.authorizationStatus {
            case .authorized, .limited:
                if viewModel.isLoadingAlbums {
                    HStack {
                        ProgressView()
                        Text("Loading albums…").foregroundStyle(.secondary)
                    }
                } else if viewModel.albums.isEmpty {
                    Text("No albums found").foregroundStyle(.secondary)
                } else {
                    Picker("Selected Album", selection: albumIDBinding) {
                        Text("None").tag(Optional<String>.none)
                        ForEach(viewModel.albums) { album in
                            Text(album.name)
                                .tag(Optional(album.id))
                        }
                    }
                    .pickerStyle(.navigationLink)
                }
            case .denied, .restricted:
                Label {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Photos access denied")
                            .foregroundStyle(.primary)
                        Text("Open Settings → Privacy → Photos to allow access.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                }
            default:
                Text("Requesting Photos access…").foregroundStyle(.secondary)
            }
        }
    }

    private var albumIDBinding: Binding<String?> {
        Binding(
            get: { viewModel.settings.selectedAlbumID },
            set: { newID in
                if let id = newID, let album = viewModel.albums.first(where: { $0.id == id }) {
                    viewModel.selectAlbum(album)
                }
            }
        )
    }

    // MARK: - Interval Section

    private var intervalSection: some View {
        Section("Slideshow Interval") {
            Picker("Interval Type", selection: $viewModel.settings.intervalType) {
                ForEach(IntervalType.allCases, id: \.self) { type in
                    Text(type.displayName).tag(type)
                }
            }
            .pickerStyle(.segmented)

            if viewModel.settings.intervalType == .fixed {
                HStack {
                    Text("Duration")
                    Spacer()
                    TextField("Seconds", value: $viewModel.settings.fixedInterval, format: .number)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 80)
                        .focused($focusedField, equals: .fixedInterval)
                    Text("sec").foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
                .onTapGesture { focusedField = .fixedInterval }
            } else {
                HStack {
                    Text("Minimum")
                    Spacer()
                    TextField("Min", value: $viewModel.settings.randomIntervalMin, format: .number)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 80)
                        .focused($focusedField, equals: .randomMin)
                    Text("sec").foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
                .onTapGesture { focusedField = .randomMin }
                HStack {
                    Text("Maximum")
                    Spacer()
                    TextField("Max", value: $viewModel.settings.randomIntervalMax, format: .number)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 80)
                        .focused($focusedField, equals: .randomMax)
                    Text("sec").foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
                .onTapGesture { focusedField = .randomMax }
            }
        }
    }

    // MARK: - Blackout Section

    private var blackoutSection: some View {
        Section("Blackout Hours") {
            Toggle("Enable Blackout Hours", isOn: $viewModel.settings.blackoutEnabled)

            if viewModel.settings.blackoutEnabled {
                DatePicker(
                    "Start Time",
                    selection: $viewModel.blackoutStartDate,
                    displayedComponents: .hourAndMinute
                )
                DatePicker(
                    "End Time",
                    selection: $viewModel.blackoutEndDate,
                    displayedComponents: .hourAndMinute
                )
            }
        }
    }

    // MARK: - Display Section

    private var displaySection: some View {
        Section("Display") {
            Picker("Display Mode", selection: $viewModel.settings.displayMode) {
                ForEach(DisplayMode.allCases, id: \.self) { mode in
                    VStack(alignment: .leading) {
                        Text(mode.displayName)
                        Text(mode.description)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .tag(mode)
                }
            }
            .pickerStyle(.navigationLink)
            Toggle("Keep Display On", isOn: $viewModel.settings.keepDisplayOn)
            Toggle("Show Clock & Date", isOn: $viewModel.settings.showClockOverlay)
        }
    }

    // MARK: - Version Footer

    private var versionFooter: some View {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
        let build   = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
        return Text("Mantlebox v\(version) (\(build))")
            .font(.footnote)
            .foregroundStyle(.tertiary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .listRowBackground(Color.clear)
    }
}
