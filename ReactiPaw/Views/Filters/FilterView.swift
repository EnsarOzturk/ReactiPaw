//
//  FilterView.swift
//  ReactiPaw
//
//  Created by Ensar on 23.09.2025.
//

import SwiftUI

struct FilterView: View {
    @StateObject private var filterManager = FilterManager()
    @State private var tempFilters: FilterPreferences
    let onFiltersChanged: (FilterPreferences) -> Void
    @Environment(\.dismiss) private var dismiss

    init(currentFilters: FilterPreferences, onFiltersChanged: @escaping (FilterPreferences) -> Void) {
        self._tempFilters = State(initialValue: currentFilters)
        self.onFiltersChanged = onFiltersChanged
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Header with active filter count
                    filterHeaderView

                    // Distance Section
                    distanceFilterSection

                    Divider()

                    // Size Section
                    sizeFilterSection

                    Divider()

                    // Age Section
                    ageFilterSection

                    Divider()

                    // Energy Level Section
                    energyFilterSection

                    Divider()

                    // Play Style Section
                    playStyleFilterSection

                    Divider()

                    // Reactivity Section
                    reactivityFilterSection

                    Divider()

                    // Gender & Neutered Section
                    additionalFiltersSection

                    Divider()

                    // Compatibility Score Section
                    compatibilityFilterSection

                    // Apply/Reset Buttons
                    actionButtonsSection
                }
                .padding()
            }
            .navigationTitle("Filtreler")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("İptal") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Temizle") {
                        tempFilters = FilterPreferences()
                    }
                    .foregroundColor(.red)
                }
            }
        }
    }

    // MARK: - View Components

    private var filterHeaderView: some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: "line.horizontal.3.decrease.circle")
                    .font(.title2)
                    .foregroundColor(.blue)

                Text("Arama Filtreleri")
                    .font(.title2)
                    .fontWeight(.bold)

                Spacer()

                if tempFilters.hasActiveFilters {
                    Text("\(tempFilters.activeFilterCount) aktif")
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.blue.opacity(0.2))
                        .foregroundColor(.blue)
                        .cornerRadius(8)
                }
            }

            if tempFilters.hasActiveFilters {
                Text("Arama kriterleriniz uygulanacak")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    private var distanceFilterSection: some View {
        FilterSection(title: "Mesafe", icon: "location.circle") {
            DistanceRangeSlider(range: $tempFilters.distanceRange)
        }
    }

    private var sizeFilterSection: some View {
        FilterSection(title: "Boyut", icon: "scalemass") {
            SizeSelectionGrid(selectedSizes: $tempFilters.dogSizes)
        }
    }

    private var ageFilterSection: some View {
        FilterSection(title: "Yaş", icon: "calendar") {
            AgeRangeSlider(range: $tempFilters.ageRange)
        }
    }

    private var energyFilterSection: some View {
        FilterSection(title: "Enerji Seviyesi", icon: "bolt") {
            EnergyLevelSelection(selectedLevels: $tempFilters.energyLevels)
        }
    }

    private var playStyleFilterSection: some View {
        FilterSection(title: "Oyun Tarzı", icon: "gamecontroller") {
            PlayStyleSelection(selectedStyles: $tempFilters.playStylePreferences)
        }
    }

    private var reactivityFilterSection: some View {
        FilterSection(title: "Hariç Tutulacak Reaktiviteler", icon: "exclamationmark.triangle") {
            ReactivitySelection(selectedReactivities: $tempFilters.reactivityFilters)
        }
    }

    private var additionalFiltersSection: some View {
        VStack(spacing: 16) {
            FilterSection(title: "Cinsiyet", icon: "figure.dress.line.vertical.figure") {
                GenderPicker(selectedGender: $tempFilters.genderPreference)
            }

            FilterSection(title: "Kısırlaştırma", icon: "checkmark.circle") {
                NeuteredPicker(selectedNeutered: $tempFilters.isNeuteredPreference)
            }
        }
    }

    private var compatibilityFilterSection: some View {
        FilterSection(title: "Minimum Uyumluluk", icon: "heart") {
            CompatibilitySlider(minScore: $tempFilters.minCompatibilityScore)
        }
    }

    private var actionButtonsSection: some View {
        VStack(spacing: 12) {
            Button(action: applyFilters) {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                    Text("Filtreleri Uygula")
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(Color.blue)
                .cornerRadius(12)
            }

            Button("Tüm Filtreleri Temizle") {
                tempFilters = FilterPreferences()
            }
            .font(.subheadline)
            .foregroundColor(.red)
        }
        .padding(.top)
    }

    // MARK: - Actions

    private func applyFilters() {
        onFiltersChanged(tempFilters)
        dismiss()
    }
}

// MARK: - Filter Section Container

struct FilterSection<Content: View>: View {
    let title: String
    let icon: String
    let content: Content

    init(title: String, icon: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(.blue)
                Text(title)
                    .font(.headline)
                    .fontWeight(.semibold)
                Spacer()
            }

            content
        }
    }
}

// MARK: - Distance Range Slider

struct DistanceRangeSlider: View {
    @Binding var range: ClosedRange<Double>
    @State private var lowerBound: Double
    @State private var upperBound: Double

    init(range: Binding<ClosedRange<Double>>) {
        self._range = range
        self._lowerBound = State(initialValue: range.wrappedValue.lowerBound)
        self._upperBound = State(initialValue: range.wrappedValue.upperBound)
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text("\(String(format: "%.0f", lowerBound)) km")
                    .font(.subheadline)
                    .fontWeight(.medium)
                Spacer()
                Text("\(String(format: "%.0f", upperBound)) km")
                    .font(.subheadline)
                    .fontWeight(.medium)
            }

            // Custom dual slider implementation would go here
            // For now, using a simple slider for upper bound
            VStack(spacing: 8) {
                Text("Maksimum Mesafe: \(String(format: "%.0f", upperBound)) km")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Slider(value: $upperBound, in: 1...50, step: 1)
                    .accentColor(.blue)
                    .onChange(of: upperBound) { newValue in
                        range = lowerBound...newValue
                    }
            }

            // Quick selection buttons
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                ForEach([5, 10, 20, 50], id: \.self) { distance in
                    Button("\(distance)km") {
                        upperBound = Double(distance)
                        range = 1...Double(distance)
                    }
                    .font(.caption)
                    .foregroundColor(upperBound == Double(distance) ? .white : .blue)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(upperBound == Double(distance) ? Color.blue : Color.blue.opacity(0.1))
                    .cornerRadius(8)
                }
            }
        }
    }
}

// MARK: - Size Selection Grid

struct SizeSelectionGrid: View {
    @Binding var selectedSizes: Set<DogProfile.DogSize>

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
            ForEach(DogProfile.DogSize.allCases, id: \.self) { size in
                Button(action: {
                    if selectedSizes.contains(size) {
                        selectedSizes.remove(size)
                    } else {
                        selectedSizes.insert(size)
                    }
                }) {
                    HStack {
                        Image(systemName: selectedSizes.contains(size) ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(selectedSizes.contains(size) ? .blue : .gray)
                        Text(size.sizeDisplayName)
                        Spacer()
                    }
                    .padding()
                    .background(selectedSizes.contains(size) ? Color.blue.opacity(0.1) : Color.gray.opacity(0.1))
                    .cornerRadius(8)
                }
                .foregroundColor(.primary)
            }
        }
    }
}

// MARK: - Age Range Slider

struct AgeRangeSlider: View {
    @Binding var range: ClosedRange<Int>
    @State private var maxAge: Double

    init(range: Binding<ClosedRange<Int>>) {
        self._range = range
        self._maxAge = State(initialValue: Double(range.wrappedValue.upperBound))
    }

    var body: some View {
        VStack(spacing: 8) {
            Text("0 - \(Int(maxAge)) yaş")
                .font(.subheadline)
                .fontWeight(.medium)

            Slider(value: $maxAge, in: 0...15, step: 1)
                .accentColor(.blue)
                .onChange(of: maxAge) { newValue in
                    range = 0...Int(newValue)
                }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                ForEach([2, 5, 10, 15], id: \.self) { age in
                    Button("\(age) yaş") {
                        maxAge = Double(age)
                        range = 0...age
                    }
                    .font(.caption)
                    .foregroundColor(Int(maxAge) == age ? .white : .blue)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Int(maxAge) == age ? Color.blue : Color.blue.opacity(0.1))
                    .cornerRadius(8)
                }
            }
        }
    }
}

// MARK: - Energy Level Selection

struct EnergyLevelSelection: View {
    @Binding var selectedLevels: Set<Int>

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 8) {
            ForEach(1...5, id: \.self) { level in
                Button(action: {
                    if selectedLevels.contains(level) {
                        selectedLevels.remove(level)
                    } else {
                        selectedLevels.insert(level)
                    }
                }) {
                    VStack(spacing: 4) {
                        HStack(spacing: 2) {
                            ForEach(1...level, id: \.self) { _ in
                                Image(systemName: "bolt.fill")
                                    .font(.caption2)
                                    .foregroundColor(selectedLevels.contains(level) ? .white : .orange)
                            }
                        }
                        Text("\(level)")
                            .font(.caption2)
                    }
                    .padding(8)
                    .background(selectedLevels.contains(level) ? Color.blue : Color.gray.opacity(0.1))
                    .cornerRadius(8)
                }
                .foregroundColor(selectedLevels.contains(level) ? .white : .primary)
            }
        }
    }
}

// MARK: - Play Style Selection

struct PlayStyleSelection: View {
    @Binding var selectedStyles: Set<DogProfile.PlayStyle>

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 8) {
            ForEach(DogProfile.PlayStyle.allCases, id: \.self) { style in
                Button(action: {
                    if selectedStyles.contains(style) {
                        selectedStyles.remove(style)
                    } else {
                        selectedStyles.insert(style)
                    }
                }) {
                    HStack {
                        Text(style.playStyleEmoji)
                        Text(style.playStyleDisplayName)
                        Spacer()
                        if selectedStyles.contains(style) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.blue)
                        }
                    }
                    .padding()
                    .background(selectedStyles.contains(style) ? Color.blue.opacity(0.1) : Color.gray.opacity(0.1))
                    .cornerRadius(8)
                }
                .foregroundColor(.primary)
            }
        }

        if selectedStyles.isEmpty {
            Text("Oyun tarzı belirtilmezse tüm tarzlar kabul edilir")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.top, 4)
        }
    }
}

// MARK: - Reactivity Selection

struct ReactivitySelection: View {
    @Binding var selectedReactivities: Set<DogProfile.ReactivityType>

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 1), spacing: 8) {
            ForEach(DogProfile.ReactivityType.allCases.filter { $0 != .none }, id: \.self) { reactivity in
                Button(action: {
                    if selectedReactivities.contains(reactivity) {
                        selectedReactivities.remove(reactivity)
                    } else {
                        selectedReactivities.insert(reactivity)
                    }
                }) {
                    HStack {
                        Image(systemName: selectedReactivities.contains(reactivity) ? "xmark.circle.fill" : "circle")
                            .foregroundColor(selectedReactivities.contains(reactivity) ? .red : .gray)
                        Text(reactivity.reactivityDisplayName)
                        Spacer()
                    }
                    .padding()
                    .background(selectedReactivities.contains(reactivity) ? Color.red.opacity(0.1) : Color.gray.opacity(0.1))
                    .cornerRadius(8)
                }
                .foregroundColor(.primary)
            }
        }

        if selectedReactivities.isEmpty {
            Text("Hiç reaktivite seçilmezse tüm köpekler dahil edilir")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.top, 4)
        } else {
            Text("Seçilen reaktivite türlerine sahip köpekler hariç tutulur")
                .font(.caption)
                .foregroundColor(.orange)
                .padding(.top, 4)
        }
    }
}

// MARK: - Gender & Neutered Pickers

struct GenderPicker: View {
    @Binding var selectedGender: FilterPreferences.GenderFilter

    var body: some View {
        Picker("Cinsiyet", selection: $selectedGender) {
            ForEach(FilterPreferences.GenderFilter.allCases, id: \.self) { gender in
                Text(gender.rawValue).tag(gender)
            }
        }
        .pickerStyle(SegmentedPickerStyle())
    }
}

struct NeuteredPicker: View {
    @Binding var selectedNeutered: FilterPreferences.NeuteredFilter

    var body: some View {
        Picker("Kısırlaştırma", selection: $selectedNeutered) {
            ForEach(FilterPreferences.NeuteredFilter.allCases, id: \.self) { neutered in
                Text(neutered.rawValue).tag(neutered)
            }
        }
        .pickerStyle(SegmentedPickerStyle())
    }
}

// MARK: - Compatibility Slider

struct CompatibilitySlider: View {
    @Binding var minScore: Int

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Minimum %\(minScore)")
                    .font(.subheadline)
                    .fontWeight(.medium)
                Spacer()
                Text(compatibilityDescription)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Slider(value: .init(
                get: { Double(minScore) },
                set: { minScore = Int($0) }
            ), in: 0...100, step: 10)
            .accentColor(.blue)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 8) {
                ForEach([50, 70, 90], id: \.self) { score in
                    Button("%\(score)") {
                        minScore = score
                    }
                    .font(.caption)
                    .foregroundColor(minScore == score ? .white : .blue)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(minScore == score ? Color.blue : Color.blue.opacity(0.1))
                    .cornerRadius(8)
                }
            }
        }
    }

    private var compatibilityDescription: String {
        switch minScore {
        case 90...100: return "Mükemmel"
        case 80..<90: return "Harika"
        case 70..<80: return "İyi"
        case 60..<70: return "Makul"
        default: return "Tümü"
        }
    }
}

#Preview {
    FilterView(currentFilters: FilterPreferences()) { _ in }
}