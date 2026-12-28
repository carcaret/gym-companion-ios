import Domain
import Presentation
import SwiftUI
import ViewModels

/// La pestaña Historial: las cifras, el calendario, la lista de sesiones y el detalle de una. Solo pinta
/// `HistoryModel`.
struct HistoryScreen: View {
    @Bindable var model: HistoryModel
    let sync: SyncModel
    /// Mes o Año, para volver a lo mismo al abrir la app, como la pestaña (`RootView`).
    @SceneStorage("calendario") private var savedSpan: String?

    var body: some View {
        list
            .navigationTitle(HistoryText.title)
            .onAppear { model.restoreCalendarSpan(savedSpan) }
            .onChange(of: model.calendarSpan) { _, span in savedSpan = span.rawValue }
            // El detalle entra empujado, como en cualquier app de iOS: se vuelve también con el
            // botón de la barra o deslizando desde el borde.
            .navigationDestination(isPresented: Binding(presentedWhile: { model.selectedDate != nil }, onDismiss: { model.back() })) {
                // Su propia vista, que lee el modelo: construida aquí, el cambio le llegaba sin la
                // animación y las tarjetas se abrían de golpe (vídeo del CI, 2026-10-27).
                SessionDetail(model: model, sync: sync)
                    .syncToolbar {
                        Button(HistoryText.edit) { model.startEditing() }
                            .accessibilityIdentifier(AccessibilityID.sessionEdit)
                    }
                    // Se lee en su cabecera, con el día; aquí, para VoiceOver.
                    .navigationTitle(model.detailTitle)
                    .toolbar(removing: .title)
                    // Aquí también: abierto sin haber pasado por la lista (desde la ficha de un ejercicio), no
                    // lo hereda de ella y salía el título grande encima.
                    .navigationBarTitleDisplayMode(.inline)
                    .screenBackground()
            }
    }

    @ViewBuilder
    private var list: some View {
        if model.isEmpty {
            ContentUnavailableView(HistoryText.empty, systemImage: "list.clipboard", description: Text(HistoryText.emptyMessage))
        } else {
            // Por meses, como Fotos o Fitness (2026-10-27). El mes es una fila y no la cabecera de
            // la sección: en una lista `.plain` la cabecera se queda fija debajo de la barra, y eran
            // dos franjas arriba. Se va al desplazar, como en Mail o Ajustes; cada sesión ya dice
            // su día y su mes (decisión del usuario, 2026-10-28).
            List {
                FigureTiles(figures: [model.weekStreak, model.yearWorkouts]).cardRow()
                TrainingCalendarCard(model: model).cardRow()
                ForEach(model.sections) { section in
                    MonthHeader(section: section)
                    ForEach(section.rows) { row in
                        session(row, isFirst: row.id == section.rows.first?.id)
                    }
                }
            }
            .listStyle(.plain)
            .screenBackground()
            // Tirar hacia abajo sincroniza con GitHub al momento y dice cómo ha quedado. Que la lista
            // se estire aunque quepa en la pantalla (con pocas sesiones); con esto se ha visto
            // funcionar en el simulador, sin esto no se ha probado.
            .scrollBounceBehavior(.always)
            // La vibración al pasar el umbral ya la pone iOS (comprobado en el iPhone, 2026-10-27).
            .refreshable { await sync.pullToRefresh() }
        }
    }

    private func session(_ row: HistoryModel.Row, isFirst: Bool) -> some View {
        Button { model.open(row.date) } label: { HistoryRowView(row: row, hasDivider: !isFirst) }
            .buttonStyle(.card)
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
            .swipeActions {
                // Sin `role: .destructive`: con ese rol la lista da la fila por borrada al
                // tocarlo y la quita antes de que se confirme. El rojo, a mano.
                Button(HistoryText.deleteConfirm, systemImage: "trash") { Task { await model.requestDelete(row.date) } }
                    .tint(Color(Palette.actionRed))
            }
            // Colgado de su fila, como quitar un ejercicio del entreno (repaso de la
            // HIG, 2026-10-28): el botón de deslizar desaparece al tocarlo, la fila no.
            // `presenting` le pasa el aviso a la acción: SwiftUI cierra el globo (y lo
            // descarta) antes de ejecutarla.
            .confirmationDialog(model.deletePrompt?.title ?? "", isPresented: Binding(presentedWhile: { model.deletePrompt?.date == row.date }, onDismiss: { model.cancelDelete() }), titleVisibility: .visible, presenting: model.deletePrompt) { prompt in
                Button(HistoryText.deleteSession, role: .destructive) { Task { await model.confirmDelete(prompt) } }
                Button(FormText.cancel, role: .cancel) { model.cancelDelete() }
            } message: { prompt in
                Text(prompt.message)
            }
            .accessibilityIdentifier(AccessibilityID.history(row.date.iso))
    }
}
