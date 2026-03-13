import Foundation
import Combine

class Messaging: ObservableObject {
    static let messages$ = PassthroughSubject<[AppMessage], Never>()
}
