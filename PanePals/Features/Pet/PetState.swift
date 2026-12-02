enum PetState: Equatable {
    case idle
    case crawling
    case startled
    case running
    case hiding
}

enum PetEvent: Equatable {
    case startCrawling
    case stopCrawling
    case startled
    case reset
}
