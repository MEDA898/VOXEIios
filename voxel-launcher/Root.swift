import SwiftUI
import UniformTypeIdentifiers

/// The launcher's own window: Play, Add-ons, Search and Settings over the game.
/// `horizon_launcher_present` (Present.swift) puts this in a hosting controller once the engine's
/// window is up; Play and a failed start are the two ways back to the game under it.
struct LauncherRoot: View {
    @StateObject private var store = LauncherStore()
    @StateObject private var addons = AddonStore()
    @StateObject private var updates = UpdateChecker()
    @StateObject private var accounts = AccountStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        RootView()
            .environmentObject(store)
            .environmentObject(addons)
            .environmentObject(updates)
            .environmentObject(accounts)
            .tint(.ember)
            .task { await store.load() }
            .task { handOverAccounts() }
            .onChange(of: scenePhase) { phase in
                if phase == .active { Task { await store.load() } }
            }
    }

    /// Every Play waits for an account, and the game takes the choice from here (GameLink's
    /// `prepareSession`): a signed-in account, or explicitly offline.
    private func handOverAccounts() {
        RealLauncherService.shared.prepareSession = {
            guard let account = accounts.selected else {
                let answer = await Bridge.send("launcher-session off")
                guard answer.acknowledged, answer.error == nil else {
                    throw LauncherError(message: answer.error ?? "The game could not accept offline play. Try Play again.")
                }
                return
            }
            let token = try await accounts.minecraftToken(for: account)
            let data = try JSONSerialization.data(withJSONObject: [
                "name": account.name, "uuid": account.id, "access_token": token, "user_type": "msa",
            ])
            let answer = await Bridge.send("launcher-session " + String(decoding: data, as: UTF8.self))
            guard answer.acknowledged, answer.error == nil else {
                throw LauncherError(message: answer.error ?? "The game could not accept your account. Try Play again.")
            }
        }
    }
}


@MainActor
struct RootView: View {
    @EnvironmentObject private var store: LauncherStore
    @EnvironmentObject private var accounts: AccountStore
    @StateObject private var transfer = GameFilesDownload()
    @ObservedObject private var link = RealLauncherService.shared.voxelGame
    @State private var tab = 0
    @State private var chooseFile = false
    @State private var showNewWorld = false
    @State private var showRemove = false
    @State private var error: String?
    private let accent = Color(red: 0.30, green: 0.84, blue: 0.62)
    private let canvas = Color(red: 0.055, green: 0.075, blue: 0.105)
    private var ready: Bool { store.game?.installed == true }
    var body: some View {
        TabView(selection: $tab) {
            NavigationStack { page { home } }
                .tabItem { Label("Главная", systemImage: "house.fill") }.tag(0)
            NavigationStack { page { resources } }
                .tabItem { Label("Ресурсы", systemImage: "arrow.down.circle") }.tag(1)
            NavigationStack { page { worlds } }
                .tabItem { Label("Миры", systemImage: "globe") }.tag(2)
            NavigationStack { settings }
                .tabItem { Label("Настройки", systemImage: "gearshape") }.tag(3)
        }
        .tint(accent).preferredColorScheme(.dark)
        .onChange(of: transfer.state) { state in
            if case .done = state { Task { await store.load(); await link.refresh() } }
        }
        .task { await link.watch() }
        .fileImporter(isPresented: $chooseFile, allowedContentTypes: [.zip]) { result in
            switch result {
            case .success(let url): Task { await transfer.importPreparedFile(url) }
            case .failure(let failure): error = failure.localizedDescription
            }
        }
        .sheet(isPresented: $showNewWorld) {
            NewWorldSheet { configuration in
                showNewWorld = false
                Task { await link.create(configuration) }
            }
        }
        .alert("Voxel", isPresented: Binding(get: { error != nil || store.launchError != nil || link.problem != nil }, set: { if !$0 { error = nil; store.launchError = nil; link.problem = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(error ?? store.launchError ?? link.problem ?? "") }
        .confirmationDialog("Удалить игровые данные?", isPresented: $showRemove) {
            Button("Удалить", role: .destructive) { Task { await store.removeGame(); await link.refresh() } }
        } message: { Text("Сохранённые миры остаются на устройстве.") }
    }
    private func page<C: View>(@ViewBuilder content: () -> C) -> some View {
        ScrollView { VStack(alignment: .leading, spacing: 20, content: content).padding(20).frame(maxWidth: 680).frame(maxWidth: .infinity) }
            .background(canvas.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
    }
    private func heading(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.system(size: 34, weight: .heavy, design: .rounded))
            Text(detail).font(.subheadline).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
    private func panel<C: View>(@ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 14, content: content).padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 22))
    }
    private func action(_ title: String, _ icon: String, _ handler: @escaping () -> Void) -> some View {
        Button(action: handler) {
            Label(title, systemImage: icon).font(.headline)
                .frame(maxWidth: .infinity, minHeight: 48)
        }.buttonStyle(.borderedProminent).tint(accent).foregroundStyle(.black)
    }
    private var home: some View {
        VStack(alignment: .leading, spacing: 20) {
            heading("VOXEL", "Нативная игра • Rust / Metal")
            ZStack(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: 26).fill(LinearGradient(colors: [Color(red: 0.10, green: 0.33, blue: 0.29), canvas], startPoint: .topTrailing, endPoint: .bottomLeading))
                Image(systemName: "cube.transparent.fill").font(.system(size: 112, weight: .light)).foregroundStyle(accent.opacity(0.32)).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing).padding(20)
                VStack(alignment: .leading, spacing: 8) {
                    Text("JAVA EDITION").font(.caption.weight(.bold)).tracking(3).foregroundStyle(accent)
                    Text(store.game?.id ?? "26.3").font(.system(size: 46, weight: .heavy, design: .monospaced))
                    Text("Horizon Engine").foregroundStyle(.secondary)
                }.padding(24)
            }.frame(height: 230)
            panel {
                Label(ready ? "Данные установлены" : "Требуются игровые данные", systemImage: ready ? "checkmark.circle.fill" : "externaldrive.badge.plus")
                    .font(.headline)
                if store.isLaunching { ProgressView("Запуск игры…") }
                action(ready ? "Играть" : "Установить ресурсы", ready ? "play.fill" : "arrow.down") {
                    if ready { Task { await store.launch() } } else { tab = 1 }
                }.disabled(store.isLaunching || transfer.busy)
                if case .failed(let message) = store.loadState {
                    Text(message).font(.caption).foregroundStyle(.secondary)
                    Button("Обновить состояние") { Task { await store.load() } }
                }
            }
            Text("Независимый клиент на основе Horizon. Неофициальное приложение Minecraft.").font(.caption).foregroundStyle(.secondary)
        }
    }
    private var resources: some View {
        VStack(alignment: .leading, spacing: 20) {
            heading("Ресурсы", "Установка подготовленных данных Horizon")
            panel {
                Label(ready ? "Установлено" : "Не установлено", systemImage: ready ? "checkmark.circle" : "externaldrive")
                Text("Импортируйте ZIP, созданный horizon-prepare из вашей копии Java Edition, или скачайте такой архив с разрешённого сервера.").font(.subheadline).foregroundStyle(.secondary)
                action("Выбрать ZIP", "folder") { chooseFile = true }.disabled(transfer.busy)
                TextField("https://…/resources.zip", text: $transfer.link)
                    .textInputAutocapitalization(.never).autocorrectionDisabled().keyboardType(.URL).textFieldStyle(.roundedBorder)
                    .disabled(transfer.busy)
                SecureField("Токен доступа (если нужен)", text: $transfer.token).textFieldStyle(.roundedBorder).disabled(transfer.busy)
                action("Загрузить данные", "arrow.down") { transfer.start(gameFilesOnly: true) }
                    .disabled(transfer.busy || transfer.link.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                transferStatus
                if transfer.canCancel { Button("Отменить", role: .destructive) { transfer.cancel() } }
                if ready { Button("Удалить данные", role: .destructive) { showRemove = true }.disabled(transfer.busy) }
            }
        }
    }
    @ViewBuilder private var transferStatus: some View {
        switch transfer.state {
        case .idle: EmptyView()
        case .findingSource: ProgressView("Поиск источника…")
        case .downloading(let done, let total):
            if total > 0 {
                ProgressView(value: min(1, Double(done) / Double(total)))
                Text("\(Int(min(100, max(0, Double(done) / Double(total) * 100))))%").monospacedDigit()
            } else { ProgressView("Загрузка…") }
            Text(ByteCountFormatter.string(fromByteCount: done, countStyle: .file)).font(.caption)
        case .preparingArchive: ProgressView("Проверка архива…")
        case .cancellingArchive: ProgressView("Отмена…")
        case .installing: ProgressView("Установка…")
        case .done(let message): Label(message, systemImage: "checkmark.circle").foregroundStyle(accent)
        case .failed(let message): Text(message).foregroundStyle(.red)
        }
    }
    private var worlds: some View {
        VStack(alignment: .leading, spacing: 20) {
            heading("Миры", "Локальные сохранения Java Edition")
            if ready {
                WorldsSection(link: link, newWorld: { showNewWorld = true })
            } else {
                panel { Text("Сначала установите игровые данные."); action("Ресурсы", "arrow.down") { tab = 1 } }
            }
        }
    }
    private var settings: some View {
        Form {
            Section("Графика") {
                Picker("Лимит FPS", selection: $store.settings.frameRate) {
                    Text("30").tag(30); Text("60").tag(60); Text("120").tag(120)
                }
                LabeledContent("Масштаб", value: store.settings.resolutionScale.formatted(.percent))
                Slider(value: $store.settings.resolutionScale, in: 0.5...1, step: 0.05)
                Text("Дополнительные параметры графики доступны в меню игры.").font(.caption)
            }
            Section("Управление") {
                Toggle("Переключение бега", isOn: $store.settings.toggleSprint)
                Toggle("Вибрация", isOn: $store.settings.hapticsEnabled)
                NavigationLink("Сенсорное управление") { TouchControlsSettings() }
            }
            Section("Профиль") { NavigationLink("Аккаунты / офлайн") { AccountsView() } }
            Section("О приложении") {
                LabeledContent("Движок", value: "Horizon")
                LabeledContent("Версия", value: store.game?.id ?? "26.3")
                NavigationLink("Диагностика") { LogsSettings() }
            }
        }.navigationTitle("Настройки")
    }
}
