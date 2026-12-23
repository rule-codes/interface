#if !hasFeature(Embedded)
    extension Interface.Unimplemented {
        internal protocol Empty {
            static var empty: Self { get }
        }
    }

    extension Interface.Unimplemented.Empty {
        static func initialize(_ memory: UnsafeMutableRawPointer) {
            unsafe memory.initializeMemory(as: Self.self, to: empty)
        }
    }

    extension Optional: Interface.Unimplemented.Empty {
        static var empty: Self { nil }
    }

    extension AsyncStream: Interface.Unimplemented.Empty {
        static var empty: Self { AsyncStream { $0.finish() } }
    }

    extension AsyncThrowingStream: Interface.Unimplemented.Empty where Failure == any Swift.Error {
        static var empty: Self { AsyncThrowingStream { $0.finish() } }
    }
#endif
