import Foundation

extension Date {
    var hourLabel: String {
        let f = DateFormatter()
        f.dateFormat = "h a"
        return f.string(from: self)
    }

    var shortTimeLabel: String {
        let f = DateFormatter()
        f.timeStyle = .short
        f.dateStyle = .none
        return f.string(from: self)
    }

    var fullDateTimeLabel: String {
        let f = DateFormatter()
        f.dateFormat = "EEEE, MMM d yyyy  h:mm a"
        return f.string(from: self)
    }
}
