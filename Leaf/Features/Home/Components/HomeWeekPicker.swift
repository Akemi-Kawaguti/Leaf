//
//  HomeWeekPicker.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 08/12/26.
//

import SwiftUI

struct HomeWeekPicker: View {
    let selectedDay: Date
    let timeZone: TimeZone
    let onSelect: (Date) -> Void

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "pt_BR")
        calendar.timeZone = timeZone
        calendar.firstWeekday = 1
        return calendar
    }

    private var daysOfWeek: [Date] {
        guard let week = calendar.dateInterval(
            of: .weekOfYear,
            for: selectedDay
        ) else {
            return []
        }

        return (0..<7).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: week.start)
        }
    }

    private func label(for date: Date, template: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = calendar.locale
        formatter.calendar = calendar
        formatter.timeZone = timeZone
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter.string(from: date)
    }

    private func moveWeek(by offset: Int) {
        if let day = calendar.date(
            byAdding: .weekOfYear,
            value: offset,
            to: selectedDay
        ) {
            onSelect(day)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(label(for: selectedDay, template: "MMMyyyy"))
                    .font(.headline)

                Spacer()

                Button {
                    moveWeek(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Semana anterior")

                Button {
                    moveWeek(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Próxima semana")
            }

            HStack(spacing: 4) {
                ForEach(daysOfWeek, id: \.self) { day in
                    let isSelected = calendar.isDate(day, inSameDayAs: selectedDay)

                    Button {
                        onSelect(day)
                    } label: {
                        VStack(spacing: 6) {
                            Text(label(for: day, template: "EEE"))
                                .font(.caption2)
                                .foregroundStyle(.secondary)

                            Text(label(for: day, template: "dd"))
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(.background, in: .rect(cornerRadius: 8))
                        .overlay {
                            if isSelected {
                                RoundedRectangle(cornerRadius: 8)
                                    .strokeBorder(Color.accentColor, lineWidth: 2)
                            }
                        }
                    }
                    .accessibilityLabel(label(for: day, template: "EEEEddMMMMyyyy"))
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    @Previewable @State var day = Date.now

    HomeWeekPicker(
        selectedDay: day,
        timeZone: .current,
        onSelect: { day = $0 }
    )
    .padding()
}
