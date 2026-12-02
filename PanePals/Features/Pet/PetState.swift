enum PetState: Equatable {
    case idle
    case cleaning
    case startled
    case running
    case hiding
}

enum PetEvent: Equatable {
    case startCleaning
    case stopCleaning
    case startled
    case reset
}
