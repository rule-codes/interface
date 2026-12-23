#if !hasFeature(Embedded)
    extension Interface.Unimplemented {
        internal protocol Empty: ~Copyable {
            static func empty() -> Self
        }
    }

    extension Interface.Unimplemented.Empty where Self: ~Copyable {
        static func initialize(_ memory: UnsafeMutableRawPointer) {
            unsafe memory.initializeMemory(as: Self.self, to: empty())
        }
    }

    extension Optional: Interface.Unimplemented.Empty where Wrapped: ~Copyable {
        static func empty() -> Self { nil }
    }

    extension AsyncStream: Interface.Unimplemented.Empty {
        static func empty() -> Self { AsyncStream { $0.finish() } }
    }

    extension AsyncThrowingStream: Interface.Unimplemented.Empty where Failure == any Swift.Error {
        static func empty() -> Self { AsyncThrowingStream { $0.finish() } }
    }
#endif
