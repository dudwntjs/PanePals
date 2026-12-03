enum PetState: Equatable {
    case idle
    case crawling
    case startled
}

enum PetEvent: Equatable {
    case startCrawling
    case stopCrawling
    case startled
    case reset
}
