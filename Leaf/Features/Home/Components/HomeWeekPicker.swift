import SwiftUI

/// The week strip of the Home tab, with a button that opens a calendar.
struct HomeWeekPicker: View {
    /// The day that is selected.
    let selectedDay: Date
    /// The household time zone, which decides where each day starts.
    let timeZone: TimeZone
    /// Called with the day the user picks.
    let onSelect: (Date) -> Void
    
    @State private var referenceDate = Date.now
    @State private var pendingDate = Date.now
    @State private var isShowingDatePicker = false
    
    private let weekOffsets = -52...52
    private let locale = Locale(identifier: "pt_BR")
    
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        calendar.timeZone = timeZone
        calendar.firstWeekday = 1
        return calendar
    }
    
    private var dateFormat: Date.FormatStyle {
        Date.FormatStyle(locale: locale, calendar: calendar, timeZone: timeZone)
    }
    
    /// The week of days and the calendar button.
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button {
                    pendingDate = selectedDay
                    isShowingDatePicker = true
                } label: {
                    HStack(spacing: 5) {
                        Text(selectedDay.formatted(dateFormat.month(.abbreviated).year()))
                            .font(.headline)
                        
                        Image(systemName: "chevron.down")
                            .font(.caption.weight(.semibold))
                    }
                    .frame(minHeight: 44)
                }
                .accessibilityLabel("Selecionar outra data")
                .accessibilityValue(selectedDay.formatted(dateFormat.month(.wide).year()))
                
                Spacer()
                
                weekButton(
                    symbol: "chevron.left",
                    label: "Semana anterior",
                    offset: selectedWeekOffset - 1
                )
                
                weekButton(
                    symbol: "chevron.right",
                    label: "Próxima semana",
                    offset: selectedWeekOffset + 1
                )
            }
            
            TabView(selection: Binding(
                get: { selectedWeekOffset },
                set: { selectWeek($0) }
            )) {
                ForEach(weekOffsets, id: \.self) { offset in
                    weekRow(offset: offset)
                        .tag(offset)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 64)
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $isShowingDatePicker) {
            datePickerSheet
        }
    }
    
    private func weekButton(
        symbol: String,
        label: String,
        offset: Int
    ) -> some View {
        Button {
            withAnimation(.snappy(duration: 0.25)) {
                selectWeek(offset)
            }
        } label: {
            Image(systemName: symbol)
                .font(.title3.weight(.medium))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(Text(label))
        .disabled(!weekOffsets.contains(offset))
    }
    
    private func weekRow(offset: Int) -> some View {
        let start = startOfWeek(offset: offset)
        let days = (0..<7).compactMap {
            calendar.date(byAdding: .day, value: $0, to: start)
        }
        
        return HStack(spacing: 5) {
            ForEach(days, id: \.self) { day in
                dayButton(day)
            }
        }
    }
    
    private func dayButton(_ day: Date) -> some View {
        let isSelected = calendar.isDate(day, inSameDayAs: selectedDay)
        let isToday = calendar.isDateInToday(day)
        let shape = RoundedRectangle(cornerRadius: 8)
        
        return Button {
            selectDay(day)
        } label: {
            VStack(spacing: 5) {
                Text(day.formatted(dateFormat.weekday(.abbreviated)))
                    .font(.caption2)
                
                Text(day.formatted(dateFormat.day(.twoDigits)))
                    .font(.headline)
                    .fontWeight(isSelected || isToday ? .bold : .regular)
            }
            .foregroundStyle(isSelected ? Color.white : Color.secondary)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background {
                if isSelected {
                    shape.fill(Color.accentColor)
                } else {
                    shape.fill(.quinary)
                }
            }
            .overlay {
                if isToday && !isSelected {
                    shape.strokeBorder(Color.accentColor, lineWidth: 1)
                }
            }
            .contentShape(Rectangle())
        }
        .accessibilityLabel(
            day.formatted(dateFormat.weekday(.wide).day().month(.wide).year())
        )
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
    
    private var datePickerSheet: some View {
        NavigationStack {
            DatePicker(
                "Data",
                selection: $pendingDate,
                in: availableDates,
                displayedComponents: .date
            )
            .datePickerStyle(.graphical)
            .labelsHidden()
            .padding()
            .navigationTitle("Ir para uma data")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        isShowingDatePicker = false
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Ir") {
                        selectDay(pendingDate)
                        isShowingDatePicker = false
                    }
                }
            }
        }
        .environment(\.locale, locale)
        .environment(\.calendar, calendar)
        .environment(\.timeZone, timeZone)
    }
    
    /// Week zero is the week in which this calendar was opened.
    private var referenceWeekStart: Date {
        calendar.dateInterval(of: .weekOfYear, for: referenceDate)?.start
        ?? calendar.startOfDay(for: referenceDate)
    }
    
    private func startOfWeek(offset: Int) -> Date {
        calendar.date(byAdding: .weekOfYear, value: offset, to: referenceWeekStart)
        ?? referenceWeekStart
    }
    
    private var selectedWeekOffset: Int {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: selectedDay),
              let days = calendar.dateComponents(
                [.day],
                from: referenceWeekStart,
                to: week.start
              ).day else {
            return 0
        }
        
        return days / 7
    }
    
    private var availableDates: ClosedRange<Date> {
        let firstDay = startOfWeek(offset: weekOffsets.lowerBound)
        let end = startOfWeek(offset: weekOffsets.upperBound + 1)
        return firstDay...end.addingTimeInterval(-1)
    }
    
    /// Moving between weeks preserves the selected weekday.
    private func selectWeek(_ offset: Int) {
        guard weekOffsets.contains(offset), offset != selectedWeekOffset else {
            return
        }
        
        let weekday = calendar.component(.weekday, from: selectedDay)
        let daysFromSunday = weekday - 1
        
        if let day = calendar.date(
            byAdding: .day,
            value: daysFromSunday,
            to: startOfWeek(offset: offset)
        ) {
            selectDay(day)
        }
    }
    
    private func selectDay(_ day: Date) {
        guard !calendar.isDate(day, inSameDayAs: selectedDay) else { return }
        onSelect(calendar.startOfDay(for: day))
    }
}

#Preview {
    @Previewable @State var day = Date.now
    
    HomeWeekPicker(
        selectedDay: day,
        timeZone: TimeZone(identifier: "America/Sao_Paulo") ?? .current,
        onSelect: { day = $0 }
    )
    .padding()
}
