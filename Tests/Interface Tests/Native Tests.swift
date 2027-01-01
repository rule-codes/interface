import Interface
import Standard_Library_Extensions_Test_Support
import Testing

@Interface
private struct Local: Local.Interface {
    final class Reference { var touched = false }
    protocol Interface { func touch(_ reference: Reference) }
}

@Test private func `inputs need no unrequested capabilities`() {
    let reference = Local.Reference()
    let local = Local(touch: { $0.reference.touched = true })
    local.touch(reference)
    #expect(reference.touched)
}

@Interface
private struct Qualified: Qualified.Interface, Swift::Sendable {
    protocol Interface { func ping() -> Bool }
}

@Test(.hang) private func `qualified native sendable controls closure storage`() async {
    let value = Qualified(ping: { _ in true })
    #expect(await Task.detached { value.ping() }.value)
}
