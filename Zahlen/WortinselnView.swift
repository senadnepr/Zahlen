import SwiftUI

struct WortinselnView: View {
    @StateObject private var store = WortinselStore()
    @State private var isShowingAddSheet = false
    @State private var editingIsland: Wortinsel?
    @State private var islandPendingDeletion: Wortinsel?

    var body: some View {
        List {
            ForEach(store.islands) { island in
                NavigationLink {
                    WortinselCardsView(islandID: island.id, store: store)
                } label: {
                    HStack {
                        Text(island.title)
                            .font(.headline)
                            .padding(.vertical, 8)
                        Spacer()
                        Text("\(island.cards.count)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .contextMenu {
                    Button {
                        editingIsland = island
                    } label: {
                        Label("Редагувати", systemImage: "pencil")
                    }

                    Button(role: .destructive) {
                        islandPendingDeletion = island
                    } label: {
                        Label("Видалити", systemImage: "trash")
                    }
                }
            }
            .onDelete { offsets in
                store.deleteIslands(at: offsets)
            }
        }
        .navigationTitle("Wortinseln")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    isShowingAddSheet = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Insel hinzufügen")
            }
        }
        .sheet(isPresented: $isShowingAddSheet) {
            AddWortinselView(store: store)
        }
        .sheet(item: $editingIsland) { island in
            EditWortinselTitleView(island: island) { newTitle in
                store.renameIsland(id: island.id, title: newTitle)
            }
        }
        .alert(
            "Остаточно видалити?",
            isPresented: Binding(
                get: { islandPendingDeletion != nil },
                set: { isPresented in
                    if !isPresented {
                        islandPendingDeletion = nil
                    }
                }
            ),
            presenting: islandPendingDeletion
        ) { island in
            Button("Так", role: .destructive) {
                store.deleteIsland(id: island.id)
                islandPendingDeletion = nil
            }
            Button("Ні", role: .cancel) {
                islandPendingDeletion = nil
            }
        } message: { island in
            Text(island.title)
        }
    }
}

struct EditWortinselTitleView: View {
    let island: Wortinsel
    let onSave: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var title: String

    init(island: Wortinsel, onSave: @escaping (String) -> Void) {
        self.island = island
        self.onSave = onSave
        _title = State(initialValue: island.title)
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Назва")) {
                    TextField("Назва острова", text: $title)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            }
            .navigationTitle("Редагувати острів")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Скасувати") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Зберегти") {
                        onSave(title)
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }
}

struct AddWortinselView: View {
    @ObservedObject var store: WortinselStore
    @Environment(\.dismiss) private var dismiss

    @State private var title: String
    @State private var rawText = ""

    init(store: WortinselStore) {
        self.store = store
        _title = State(initialValue: store.defaultTitle())
    }

    private var parsedCards: [WortinselCard] {
        WortinselTextParser.parse(rawText)
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !parsedCards.isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Назва")) {
                    TextField("Insel_yyyymmdd_nn", text: $title)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Section(
                    header: Text("Вирази та переклад"),
                    footer: Text("Вставте список у будь-якому форматі: через «—», «-», з нового рядка, у дужках або лише німецькі вирази без перекладу.")
                ) {
                    TextEditor(text: $rawText)
                        .frame(minHeight: 180)
                }

                Section(header: Text("Розпізнано карток: \(parsedCards.count)")) {
                    if parsedCards.isEmpty {
                        Text("Вставте хоча б один німецький вираз (з перекладом або без).")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(parsedCards) { card in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(card.german)
                                    .font(.subheadline.weight(.semibold))
                                if !card.ukrainian.isEmpty {
                                    Text(card.ukrainian)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
            }
            .navigationTitle("Новий острів")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Скасувати") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Зберегти") {
                        store.addIsland(title: title, cards: parsedCards)
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }
}

enum WortinselDisplayMode: String, CaseIterable, Identifiable {
    case schatten = "Schatten"
    case andenken = "Andenken"

    var id: String { rawValue }
}

enum WortinselAndenkenStatus {
    case correct
    case needsReview
}

@MainActor
final class WortinselSchattenPlayer: ObservableObject {
    @Published private(set) var isPlaying = false
    @Published private(set) var activeCardID: UUID?
    @Published private(set) var andenkenStatuses: [UUID: WortinselAndenkenStatus] = [:]
    @Published private(set) var isHandlingAndenkenAction = false

    private let speechService: SpeechService
    private var playbackTask: Task<Void, Never>?
    private var currentIndex = 0

    init(speechService: SpeechService = .shared) {
        self.speechService = speechService
    }

    func toggle(cards: [WortinselCard], mode: WortinselDisplayMode, pauseSeconds: Double) {
        if isPlaying {
            pause()
        } else {
            play(cards: cards, mode: mode, pauseSeconds: pauseSeconds)
        }
    }

    func play(cards: [WortinselCard], mode: WortinselDisplayMode, pauseSeconds: Double) {
        guard !cards.isEmpty else {
            isPlaying = false
            return
        }

        if currentIndex >= cards.count {
            currentIndex = 0
        }

        playbackTask?.cancel()
        isPlaying = true

        if mode == .andenken {
            if currentIndex == 0 && andenkenStatuses.count == cards.count {
                andenkenStatuses.removeAll()
            }
            activeCardID = cards[currentIndex].id
            return
        }

        let pauseNanoseconds = UInt64((max(0, pauseSeconds) * 1_000_000_000).rounded())

        playbackTask = Task { [weak self] in
            guard let self else { return }

            while !Task.isCancelled {
                if self.currentIndex >= cards.count {
                    self.currentIndex = 0
                }

                let card = cards[self.currentIndex]
                self.activeCardID = card.id

                await self.speechService.speakAndWait(card.german)
                if Task.isCancelled { break }

                try? await Task.sleep(nanoseconds: pauseNanoseconds)
                if Task.isCancelled { break }

                await self.speechService.speakAndWait(card.german)
                if Task.isCancelled { break }

                try? await Task.sleep(nanoseconds: pauseNanoseconds)
                if Task.isCancelled { break }

                self.currentIndex = (self.currentIndex + 1) % cards.count
            }
        }
    }

    func markAndenkenCorrect(card: WortinselCard, cards: [WortinselCard]) {
        guard isPlaying, !isHandlingAndenkenAction, activeCardID == card.id else { return }
        andenkenStatuses[card.id] = .correct
        advanceAndenken(cards: cards)
    }

    func triggerAndenkenQuestion(card: WortinselCard, cards: [WortinselCard], pauseSeconds: Double) {
        guard isPlaying, !isHandlingAndenkenAction, activeCardID == card.id else { return }
        andenkenStatuses[card.id] = .needsReview
        isHandlingAndenkenAction = true

        let pauseNanoseconds = UInt64((max(0, pauseSeconds) * 1_000_000_000).rounded())

        playbackTask?.cancel()
        playbackTask = Task { [weak self] in
            guard let self else { return }

            await self.speechService.speakAndWait(card.german)
            if Task.isCancelled {
                self.isHandlingAndenkenAction = false
                return
            }

            try? await Task.sleep(nanoseconds: pauseNanoseconds)
            if Task.isCancelled {
                self.isHandlingAndenkenAction = false
                return
            }

            self.isHandlingAndenkenAction = false
            self.advanceAndenken(cards: cards)
        }
    }

    private func advanceAndenken(cards: [WortinselCard]) {
        if currentIndex + 1 < cards.count {
            currentIndex += 1
            activeCardID = cards[currentIndex].id
        } else {
            pause()
            currentIndex = 0
            activeCardID = nil
        }
    }

    func selectCard(
        at index: Int,
        cards: [WortinselCard],
        mode: WortinselDisplayMode,
        pauseSeconds: Double
    ) {
        guard cards.indices.contains(index) else { return }
        let wasPlaying = isPlaying
        if wasPlaying {
            pause()
        }
        currentIndex = index
        activeCardID = cards[index].id
        if wasPlaying {
            play(cards: cards, mode: mode, pauseSeconds: pauseSeconds)
        }
    }

    func pause() {
        playbackTask?.cancel()
        playbackTask = nil
        speechService.stopSpeaking()
        isHandlingAndenkenAction = false
        isPlaying = false
    }

    func stopAndReset() {
        pause()
        currentIndex = 0
        activeCardID = nil
        andenkenStatuses.removeAll()
    }
}

struct WortinselCardsView: View {
    let islandID: String
    @ObservedObject var store: WortinselStore
    @StateObject private var player = WortinselSchattenPlayer()
    @AppStorage private var displayMode: WortinselDisplayMode
    @AppStorage("wortinselSpeechPauseSeconds") private var speechPauseSeconds: Double = 1.5
    @State private var unselectedCardIDs: Set<UUID> = []
    @State private var editingCard: WortinselCard?
    @State private var cardPendingDeletion: WortinselCard?

    private var island: Wortinsel? {
        store.islands.first { $0.id == islandID }
    }

    private var cards: [WortinselCard] {
        island?.cards ?? []
    }

    private var selectedCards: [WortinselCard] {
        cards.filter { !unselectedCardIDs.contains($0.id) }
    }

    private var playableCards: [WortinselCard] {
        displayMode == .schatten ? selectedCards : cards
    }

    private var selectedCount: Int {
        selectedCards.count
    }

    private var selectionBadgeColor: Color {
        if selectedCount == 0 {
            return .secondary
        } else if selectedCount == cards.count {
            return .accentColor
        } else {
            return .orange
        }
    }

    init(islandID: String, store: WortinselStore) {
        self.islandID = islandID
        self.store = store
        self._displayMode = AppStorage(
            wrappedValue: .schatten,
            "wortinsel_display_mode_\(islandID)"
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button {
                    player.toggle(cards: playableCards, mode: displayMode, pauseSeconds: speechPauseSeconds)
                } label: {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.headline)
                        .frame(width: 44, height: 32)
                }
                .buttonStyle(.borderedProminent)
                .disabled(displayMode == .schatten && selectedCards.isEmpty)
                .accessibilityLabel(player.isPlaying ? "Pause" : "Play")

                Picker("Modus", selection: $displayMode) {
                    ForEach(WortinselDisplayMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color(.systemGroupedBackground))

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                            let isActive = player.activeCardID == card.id
                            let isInteractiveAndenken = displayMode == .andenken && player.isPlaying && isActive
                            let isSelectedForSchatten = !unselectedCardIDs.contains(card.id)

                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 8) {
                                    if displayMode == .schatten || card.ukrainian.isEmpty {
                                        Text(card.german)
                                            .font(.headline)
                                            .foregroundStyle(.primary)
                                    }

                                    if !card.ukrainian.isEmpty {
                                        Text(card.ukrainian)
                                            .font(displayMode == .andenken ? .headline : .subheadline)
                                            .foregroundStyle(displayMode == .andenken ? .primary : .secondary)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    if displayMode == .schatten {
                                        if let selectedIndex = selectedCards.firstIndex(where: { $0.id == card.id }) {
                                            player.selectCard(at: selectedIndex, cards: selectedCards, mode: displayMode, pauseSeconds: speechPauseSeconds)
                                        }
                                    } else {
                                        player.selectCard(at: index, cards: cards, mode: displayMode, pauseSeconds: speechPauseSeconds)
                                    }
                                }

                                if displayMode == .schatten {
                                    Button {
                                        toggleCardSelection(card)
                                    } label: {
                                        Image(systemName: isSelectedForSchatten ? "checkmark.circle.fill" : "circle")
                                            .font(.title3)
                                            .foregroundStyle(isSelectedForSchatten ? Color.accentColor : Color.secondary.opacity(0.45))
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel(isSelectedForSchatten ? "Обрано" : "Обрати")
                                }

                                if displayMode == .andenken {
                                    HStack(spacing: 12) {
                                        Button {
                                            player.markAndenkenCorrect(card: card, cards: cards)
                                        } label: {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.title2)
                                                .foregroundStyle(checkmarkColor(for: card))
                                        }
                                        .buttonStyle(.plain)
                                        .disabled(!isInteractiveAndenken || player.isHandlingAndenkenAction)
                                        .accessibilityLabel("Richtig")

                                        Button {
                                            player.triggerAndenkenQuestion(card: card, cards: cards, pauseSeconds: speechPauseSeconds)
                                        } label: {
                                            Image(systemName: "questionmark.circle.fill")
                                                .font(.title2)
                                                .foregroundStyle(isInteractiveAndenken ? Color.accentColor : Color.secondary.opacity(0.45))
                                        }
                                        .buttonStyle(.plain)
                                        .disabled(!isInteractiveAndenken || player.isHandlingAndenkenAction)
                                        .accessibilityLabel("Vorlesen")
                                    }
                                }
                            }
                            .padding(16)
                            .background(Color(.secondarySystemGroupedBackground))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(isActive ? Color.accentColor : Color.clear, lineWidth: 2)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .contextMenu {
                                Button {
                                    editingCard = card
                                } label: {
                                    Label("Редагувати", systemImage: "pencil")
                                }

                                Button(role: .destructive) {
                                    cardPendingDeletion = card
                                } label: {
                                    Label("Видалити", systemImage: "trash")
                                }
                            }
                            .id(card.id)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
                .onChange(of: player.activeCardID) {
                    guard let activeID = player.activeCardID else { return }
                    withAnimation {
                        proxy.scrollTo(activeID, anchor: .center)
                    }
                }
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(island?.title ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if displayMode == .schatten {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        toggleAllSelection()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: selectedCount == 0 ? "circle" : "checkmark.circle.fill")
                            Text("Вибір")
                            Text("\(selectedCount)")
                                .font(.caption2.weight(.semibold))
                        }
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(selectionBadgeColor)
                    }
                    .accessibilityLabel("Вибір \(selectedCount)")
                }
            }
        }
        .sheet(item: $editingCard) { card in
            EditWortinselCardView(card: card) { german, ukrainian in
                store.updateCard(
                    inIslandID: islandID,
                    cardID: card.id,
                    german: german,
                    ukrainian: ukrainian
                )
            }
        }
        .alert(
            "Остаточно видалити?",
            isPresented: Binding(
                get: { cardPendingDeletion != nil },
                set: { isPresented in
                    if !isPresented {
                        cardPendingDeletion = nil
                    }
                }
            ),
            presenting: cardPendingDeletion
        ) { card in
            Button("Так", role: .destructive) {
                if player.activeCardID == card.id || player.isPlaying {
                    player.stopAndReset()
                }
                store.deleteCard(inIslandID: islandID, cardID: card.id)
                cardPendingDeletion = nil
            }
            Button("Ні", role: .cancel) {
                cardPendingDeletion = nil
            }
        } message: { card in
            if card.ukrainian.isEmpty {
                Text(card.german)
            } else {
                Text("\(card.german)\n\(card.ukrainian)")
            }
        }
        .onChange(of: displayMode) {
            player.stopAndReset()
        }
        .onAppear {
            unselectedCardIDs = store.unselectedCardIDs(for: islandID)
            player.stopAndReset()
        }
        .onDisappear {
            player.stopAndReset()
        }
    }

    private func toggleAllSelection() {
        if selectedCount > 0 {
            unselectedCardIDs = Set(cards.map(\.id))
        } else {
            unselectedCardIDs = []
        }
        store.setUnselectedCardIDs(unselectedCardIDs, for: islandID)
        syncPlaybackAfterSelectionChange()
    }

    private func toggleCardSelection(_ card: WortinselCard) {
        if unselectedCardIDs.contains(card.id) {
            unselectedCardIDs.remove(card.id)
        } else {
            unselectedCardIDs.insert(card.id)
        }
        store.setUnselectedCardIDs(unselectedCardIDs, for: islandID)
        syncPlaybackAfterSelectionChange()
    }

    private func syncPlaybackAfterSelectionChange() {
        guard displayMode == .schatten, player.isPlaying else { return }
        if selectedCards.isEmpty {
            player.stopAndReset()
        } else if let activeID = player.activeCardID,
                  let newIndex = selectedCards.firstIndex(where: { $0.id == activeID }) {
            player.selectCard(at: newIndex, cards: selectedCards, mode: displayMode, pauseSeconds: speechPauseSeconds)
        } else {
            player.selectCard(at: 0, cards: selectedCards, mode: displayMode, pauseSeconds: speechPauseSeconds)
        }
    }

    private func checkmarkColor(for card: WortinselCard) -> Color {
        switch player.andenkenStatuses[card.id] {
        case .correct:
            return .green
        case .needsReview:
            return .red
        case nil:
            let isActive = player.isPlaying && player.activeCardID == card.id
            return isActive ? Color.secondary : Color.secondary.opacity(0.45)
        }
    }
}

struct EditWortinselCardView: View {
    let card: WortinselCard
    let onSave: (String, String) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var german: String
    @State private var ukrainian: String

    init(card: WortinselCard, onSave: @escaping (String, String) -> Void) {
        self.card = card
        self.onSave = onSave
        _german = State(initialValue: card.german)
        _ukrainian = State(initialValue: card.ukrainian)
    }

    private var canSave: Bool {
        !german.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Німецький вираз")) {
                    TextField("Німецький текст", text: $german, axis: .vertical)
                        .lineLimit(2...5)
                }

                Section(header: Text("Український переклад")) {
                    TextField("Переклад українською", text: $ukrainian, axis: .vertical)
                        .lineLimit(2...5)
                }
            }
            .navigationTitle("Редагувати картку")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Скасувати") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Зберегти") {
                        onSave(german, ukrainian)
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        WortinselnView()
    }
}
