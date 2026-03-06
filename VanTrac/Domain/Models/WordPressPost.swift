import Foundation

struct WordPressPost: Hashable {
    let link: String
    let title: String?

    init(link: String, title: String? = nil) {
        self.link = link
        self.title = title
    }
}
