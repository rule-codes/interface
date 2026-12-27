extension Interface {
    indirect enum Tree<Element> {
        case empty
        case one(Element)
        case join(Self, Self)
    }
}
