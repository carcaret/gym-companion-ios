import Domain
import GymCoreTesting
import Testing
import ViewModels

/// El entreno en curso es una pantalla encima de Entrenar: se puede volver sin terminarlo (#133).
@MainActor
@Suite("Entrar y salir del entreno")
struct TodayWorkoutScreenTests {
    @Test("empezar lo abre")
    func start() async {
        let today = await TodayHarness.make()
        #expect(!today.model.isWorkoutPresented)
        await today.start()
        #expect(today.model.isWorkoutPresented)
    }

    @Test("volver deja el entreno en curso, y se puede seguir")
    func leaveAndResume() async {
        let today = await TodayHarness.started()
        today.model.leaveWorkout()
        #expect(!today.model.isWorkoutPresented)
        #expect(today.model.hasActiveWorkout)
        #expect(await today.savedToday?.completed == false)
        today.model.resumeWorkout()
        #expect(today.model.isWorkoutPresented)
    }

    @Test("terminarlo la cierra, y el siguiente se abre al empezar aunque se saliera del anterior")
    func finish() async {
        let today = await TodayHarness.started()
        today.model.leaveWorkout()
        today.model.resumeWorkout()
        await today.finish()
        #expect(!today.model.isWorkoutPresented)
        #expect(!today.model.hasActiveWorkout)
        await today.start("DIA2")
        #expect(today.model.isWorkoutPresented)
    }

    @Test("sin entreno en curso no hay a qué seguir")
    func nothingToResume() async {
        let today = await TodayHarness.make()
        today.model.resumeWorkout()
        #expect(!today.model.isWorkoutPresented)
    }
}
