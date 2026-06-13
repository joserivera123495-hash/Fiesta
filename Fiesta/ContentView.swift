import SwiftUI

// MARK: - App State

class AppState: ObservableObject {
    @Published var currentUser: AppUser? = AppUser(id: UUID().uuidString, name: "Jose", email: "jose@example.com", role: .customer)
    @Published var bookings: [Booking] = Booking.samples
    @Published var messages: [Message] = Message.samples
    @Published var reviews: [Review] = Review.samples

    func sendBookingRequest(vendor: Vendor, event: EventDetails) -> Booking {
        let booking = Booking(
            id: UUID().uuidString,
            vendor: vendor,
            event: event,
            status: .pending,
            createdAt: Date(),
            totalAmount: vendor.basePrice
        )
        bookings.insert(booking, at: 0)
        let msg = Message(
            id: UUID().uuidString,
            vendorId: vendor.id,
            vendorName: vendor.name,
            vendorCategory: vendor.category,
            lastMessage: "Booking request sent for your \(event.eventType.title).",
            timestamp: Date(),
            unread: false,
            thread: [
                ChatMessage(id: UUID().uuidString, text: "Hi! I sent a booking request for my \(event.eventType.title) on \(event.date.formatted(date: .abbreviated, time: .omitted)).", isFromUser: true, timestamp: Date()),
                ChatMessage(id: UUID().uuidString, text: "Thanks for reaching out! We'll review your request and get back to you soon.", isFromUser: false, timestamp: Date().addingTimeInterval(60))
            ]
        )
        messages.insert(msg, at: 0)
        return booking
    }
}

// MARK: - Root

@main
struct FiestaApp: App {
    @StateObject private var appState = AppState()
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            ExploreView()
                .tabItem { Label("Explore", systemImage: "sparkles") }
                .tag(0)

            BookingsView()
                .tabItem { Label("Bookings", systemImage: "calendar") }
                .tag(1)
                .badge(appState.bookings.filter { $0.status == .pending }.count)

            MessagesView()
                .tabItem { Label("Messages", systemImage: "bubble.left.and.bubble.right") }
                .tag(2)
                .badge(appState.messages.filter { $0.unread }.count)

            ProfileView()
                .tabItem { Label("Profile", systemImage: "person.crop.circle") }
                .tag(3)
        }
        .tint(.black)
    }
}

// MARK: - Explore

struct ExploreView: View {
    @State private var query = ""
    @State private var selectedCategory: VendorCategory = .catering

    var filteredVendors: [Vendor] {
        Vendor.sample.filter { vendor in
            let matchesCategory = vendor.category == selectedCategory
            let matchesQuery = query.isEmpty
                || vendor.name.localizedCaseInsensitiveContains(query)
                || vendor.city.localizedCaseInsensitiveContains(query)
            return matchesCategory && matchesQuery
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    createFiestaButton
                    searchBar
                    categoryScroll
                    vendorSection
                }
                .padding(.bottom, 30)
            }
            .background(Color(.systemBackground))
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Fiesta")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                Text("Plan your whole event in one place")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            NavigationLink { SettingsPrivacyView() } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.title3)
                    .foregroundStyle(.primary)
                    .padding(10)
                    .background(Color(.systemGray6))
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
    }

    private var createFiestaButton: some View {
        NavigationLink { CreateFiestaView() } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: "party.popper.fill")
                        .font(.title2)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.headline)
                }
                Text("FIESTA")
                    .font(.system(size: 38, weight: .heavy, design: .rounded))
                    .tracking(2)
                Text("Create a party and find food, cakes, balloons, DJs, rentals, and more.")
                    .font(.subheadline)
                    .multilineTextAlignment(.leading)
                    .opacity(0.85)
            }
            .foregroundStyle(.white)
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.black)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .shadow(color: .black.opacity(0.15), radius: 10, y: 6)
        }
        .padding(.horizontal, 16)
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("Search vendors or cities", text: $query)
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }
            }
        }
        .padding(14)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, 16)
    }

    private var categoryScroll: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Browse services")
                .font(.headline)
                .padding(.horizontal, 16)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(VendorCategory.allCases) { cat in
                        CategoryChip(category: cat, isSelected: selectedCategory == cat) {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                                selectedCategory = cat
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    private var vendorSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(selectedCategory.title).font(.headline)
                Spacer()
                Text("\(filteredVendors.count) vendors")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)

            if filteredVendors.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .font(.largeTitle)
                        .foregroundStyle(.tertiary)
                    Text("No vendors found")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 40)
            } else {
                VStack(spacing: 14) {
                    ForEach(filteredVendors) { vendor in
                        NavigationLink { VendorDetailView(vendor: vendor) } label: {
                            VendorCard(vendor: vendor)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }
}

// MARK: - Create Fiesta Flow (Multi-Step)

struct CreateFiestaView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var step = 0
    @State private var event = EventDetails()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                StepProgressBar(currentStep: step, totalSteps: 6)
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                TabView(selection: $step) {
                    EventTypeStep(event: $event).tag(0)
                    DateGuestStep(event: $event).tag(1)
                    CityStep(event: $event).tag(2)
                    BudgetStep(event: $event).tag(3)
                    ServicesStep(event: $event).tag(4)
                    ReviewStep(event: event, onConfirm: {}).tag(5)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut(duration: 0.3), value: step)

                HStack(spacing: 12) {
                    if step > 0 {
                        Button {
                            withAnimation { step -= 1 }
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.headline)
                                .frame(width: 52, height: 52)
                                .background(Color(.systemGray6))
                                .clipShape(Circle())
                        }
                        .foregroundStyle(.primary)
                    }

                    if step < 4 {
                        Button {
                            withAnimation { step += 1 }
                        } label: {
                            Text("Continue")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(Color.black)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                    } else if step == 4 {
                        Button {
                            withAnimation { step += 1 }
                        } label: {
                            Text("Review Event")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(Color.black)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                    } else {
                        NavigationLink {
                            FiestaResultsView(event: event)
                        } label: {
                            Text("Find Vendors")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(Color.black)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .navigationTitle("Create Party")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct StepProgressBar: View {
    let currentStep: Int
    let totalSteps: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<totalSteps, id: \.self) { i in
                RoundedRectangle(cornerRadius: 2)
                    .fill(i <= currentStep ? Color.black : Color(.systemGray5))
                    .frame(height: 4)
                    .animation(.spring(response: 0.3), value: currentStep)
            }
        }
    }
}

struct StepContainer<Content: View>: View {
    let icon: String
    let title: String
    let subtitle: String
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(icon)
                        .font(.system(size: 40))
                    Text(title)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                content
            }
            .padding(24)
        }
    }
}

struct EventTypeStep: View {
    @Binding var event: EventDetails

    var body: some View {
        StepContainer(icon: "🎉", title: "What's the occasion?", subtitle: "Pick the type of event you're planning") {
            LazyVGrid(columns: [.init(.flexible()), .init(.flexible())], spacing: 12) {
                ForEach(EventType.allCases) { type in
                    EventTypeCard(type: type, isSelected: event.eventType == type) {
                        event.eventType = type
                    }
                }
            }
        }
    }
}

struct EventTypeCard: View {
    let type: EventType
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                Text(type.emoji)
                    .font(.system(size: 32))
                Text(type.title)
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .background(isSelected ? Color.black : Color(.systemGray6))
            .foregroundStyle(isSelected ? .white : .primary)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? Color.black : Color.clear, lineWidth: 2)
            )
        }
    }
}

struct DateGuestStep: View {
    @Binding var event: EventDetails

    var body: some View {
        StepContainer(icon: "📅", title: "When & how many?", subtitle: "Set the date and expected guest count") {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Event Date & Time")
                        .font(.headline)
                    DatePicker("", selection: $event.date, in: Date()..., displayedComponents: [.date, .hourAndMinute])
                        .datePickerStyle(.compact)
                        .labelsHidden()
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 12) {
                    Text("Number of Guests")
                        .font(.headline)
                    HStack {
                        Button {
                            if event.guestCount > 5 { event.guestCount -= 5 }
                        } label: {
                            Image(systemName: "minus")
                                .frame(width: 44, height: 44)
                                .background(Color(.systemGray6))
                                .clipShape(Circle())
                        }
                        .foregroundStyle(.primary)

                        Spacer()
                        VStack(spacing: 2) {
                            Text("\(event.guestCount)")
                                .font(.system(size: 36, weight: .bold, design: .rounded))
                            Text("guests")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()

                        Button {
                            if event.guestCount < 500 { event.guestCount += 5 }
                        } label: {
                            Image(systemName: "plus")
                                .frame(width: 44, height: 44)
                                .background(Color.black)
                                .foregroundStyle(.white)
                                .clipShape(Circle())
                        }
                    }
                    .padding(16)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }
        }
    }
}

struct CityStep: View {
    @Binding var event: EventDetails
    let rgvCities = ["Weslaco", "McAllen", "Edinburg", "Mission", "Pharr", "Harlingen", "Mercedes", "San Juan", "Alamo", "Donna", "La Joya", "Palmview"]

    var body: some View {
        StepContainer(icon: "📍", title: "Where is it?", subtitle: "Pick the city in the Rio Grande Valley") {
            VStack(spacing: 10) {
                ForEach(rgvCities, id: \.self) { city in
                    Button {
                        event.city = city
                    } label: {
                        HStack {
                            Image(systemName: "mappin.circle.fill")
                                .foregroundStyle(event.city == city ? .white : .secondary)
                            Text(city)
                                .font(.body.weight(.medium))
                            Spacer()
                            if event.city == city {
                                Image(systemName: "checkmark")
                                    .font(.subheadline.weight(.bold))
                            }
                        }
                        .padding(14)
                        .background(event.city == city ? Color.black : Color(.systemGray6))
                        .foregroundStyle(event.city == city ? .white : .primary)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
            }
        }
    }
}

struct BudgetStep: View {
    @Binding var event: EventDetails

    var body: some View {
        StepContainer(icon: "💰", title: "What's your budget?", subtitle: "Set how much you want to spend for the full event") {
            VStack(spacing: 24) {
                VStack(spacing: 6) {
                    Text("$\(Int(event.budget))")
                        .font(.system(size: 52, weight: .heavy, design: .rounded))
                    Text("total budget")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 30)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 20))

                VStack(spacing: 6) {
                    Slider(value: $event.budget, in: 100...10000, step: 50)
                        .tint(.black)
                    HStack {
                        Text("$100").font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Text("$10,000").font(.caption).foregroundStyle(.secondary)
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Quick select")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                    LazyVGrid(columns: [.init(.flexible()), .init(.flexible())], spacing: 10) {
                        ForEach([500, 1000, 2000, 3500, 5000, 7500], id: \.self) { amount in
                            Button {
                                event.budget = Double(amount)
                            } label: {
                                Text("$\(amount)")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Int(event.budget) == amount ? Color.black : Color(.systemGray6))
                                    .foregroundStyle(Int(event.budget) == amount ? .white : .primary)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                        }
                    }
                }
            }
        }
    }
}

struct ServicesStep: View {
    @Binding var event: EventDetails

    var body: some View {
        StepContainer(icon: "✅", title: "What do you need?", subtitle: "Select all the services for your event") {
            VStack(spacing: 10) {
                ForEach(VendorCategory.allCases) { service in
                    ServiceToggleRow(
                        category: service,
                        isSelected: event.selectedServices.contains(service)
                    ) {
                        if event.selectedServices.contains(service) {
                            event.selectedServices.remove(service)
                        } else {
                            event.selectedServices.insert(service)
                        }
                    }
                }
            }
        }
    }
}

struct ServiceToggleRow: View {
    let category: VendorCategory
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(isSelected ? Color.black : Color(.systemGray5))
                        .frame(width: 40, height: 40)
                    Image(systemName: category.icon)
                        .font(.system(size: 18))
                        .foregroundStyle(isSelected ? .white : .secondary)
                }
                Text(category.title)
                    .font(.body.weight(.medium))
                Spacer()
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? Color.black : .secondary)
                    .font(.title3)
            }
            .padding(14)
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .foregroundStyle(.primary)
    }
}

struct ReviewStep: View {
    let event: EventDetails
    let onConfirm: () -> Void

    var body: some View {
        StepContainer(icon: "🎊", title: "Looks great!", subtitle: "Review your event details before finding vendors") {
            VStack(spacing: 14) {
                ReviewRow(label: "Event", value: event.eventType.title)
                ReviewRow(label: "Date", value: event.date.formatted(date: .long, time: .shortened))
                ReviewRow(label: "Guests", value: "\(event.guestCount) people")
                ReviewRow(label: "City", value: event.city)
                ReviewRow(label: "Budget", value: "$\(Int(event.budget))")

                Divider()

                VStack(alignment: .leading, spacing: 10) {
                    Text("Services needed")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    FlowLayout(items: Array(event.selectedServices)) { service in
                        HStack(spacing: 6) {
                            Image(systemName: service.icon)
                                .font(.caption)
                            Text(service.title)
                                .font(.caption.weight(.semibold))
                        }
                        .padding(.vertical, 6)
                        .padding(.horizontal, 12)
                        .background(Color.black)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
        }
    }
}

struct ReviewRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.semibold))
        }
        .padding(14)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// Simple flow layout for tags
struct FlowLayout<Item: Identifiable, ItemView: View>: View {
    let items: [Item]
    let content: (Item) -> ItemView

    @State private var totalHeight: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            self.build(width: geo.size.width)
        }
        .frame(height: totalHeight)
    }

    private func build(width: CGFloat) -> some View {
        var xOffset: CGFloat = 0
        var yOffset: CGFloat = 0
        let spacing: CGFloat = 8
        let rowHeight: CGFloat = 30

        return ZStack(alignment: .topLeading) {
            ForEach(items) { item in
                content(item)
                    .alignmentGuide(.leading) { d in
                        if xOffset + d.width > width {
                            xOffset = 0
                            yOffset -= rowHeight + spacing
                        }
                        let result = xOffset
                        if item.id == items.last?.id {
                            xOffset = 0
                        } else {
                            xOffset += d.width + spacing
                        }
                        return -result
                    }
                    .alignmentGuide(.top) { _ in
                        let result = yOffset
                        if item.id == items.last?.id {
                            yOffset = 0
                        }
                        return -result
                    }
            }
        }
        .background(GeometryReader { geo in
            Color.clear.onAppear {
                totalHeight = max(rowHeight, -geo.frame(in: .local).minY + rowHeight)
            }
        })
    }
}

// MARK: - Fiesta Results

struct FiestaResultsView: View {
    let event: EventDetails

    var matchedVendors: [Vendor] {
        Vendor.sample.filter { event.selectedServices.contains($0.category) }
    }

    var groupedVendors: [VendorCategory: [Vendor]] {
        Dictionary(grouping: matchedVendors, by: \.category)
    }

    var sortedCategories: [VendorCategory] {
        Array(event.selectedServices).sorted { $0.rawValue < $1.rawValue }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                eventSummaryCard

                if matchedVendors.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 44))
                            .foregroundStyle(.tertiary)
                        Text("No vendors found")
                            .font(.headline)
                        Text("Try selecting different services or changing your city.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 40)
                } else {
                    ForEach(sortedCategories, id: \.self) { cat in
                        if let vendors = groupedVendors[cat] {
                            categorySection(category: cat, vendors: vendors)
                        }
                    }
                }
            }
            .padding(.bottom, 30)
        }
        .navigationTitle("Your Matches")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var eventSummaryCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(event.eventType.emoji)
                    .font(.title)
                VStack(alignment: .leading, spacing: 2) {
                    Text(event.eventType.title)
                        .font(.title2.bold())
                    Text("\(event.guestCount) guests · $\(Int(event.budget)) · \(event.city)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            Text(event.date.formatted(date: .long, time: .shortened))
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack {
                Text("\(matchedVendors.count) vendors matched")
                    .font(.caption.weight(.semibold))
                    .padding(.vertical, 4)
                    .padding(.horizontal, 10)
                    .background(Color.black)
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
                Spacer()
            }
        }
        .padding(16)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .padding(.horizontal, 16)
        .padding(.top, 12)
    }

    private func categorySection(category: VendorCategory, vendors: [Vendor]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: category.icon)
                    .font(.subheadline)
                Text(category.title)
                    .font(.headline)
            }
            .padding(.horizontal, 16)

            VStack(spacing: 14) {
                ForEach(vendors) { vendor in
                    NavigationLink { VendorDetailView(vendor: vendor) } label: {
                        VendorCard(vendor: vendor)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
    }
}

// MARK: - Vendor Detail

struct VendorDetailView: View {
    @EnvironmentObject var appState: AppState
    let vendor: Vendor
    @State private var showBookingSheet = false
    @State private var bookingConfirmed = false
    @State private var confirmedBooking: Booking?
    @State private var selectedTab = 0

    var vendorReviews: [Review] {
        appState.reviews.filter { $0.vendorId == vendor.id }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                vendorHero
                    .padding(.bottom, 20)

                VStack(alignment: .leading, spacing: 20) {
                    vendorInfo
                    Divider().padding(.horizontal, 16)
                    servicesSection
                    Divider().padding(.horizontal, 16)
                    reviewsSection
                }
                .padding(.bottom, 100)
            }
        }
        .overlay(alignment: .bottom) {
            bookingBar
        }
        .navigationTitle(vendor.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showBookingSheet) {
            BookingRequestSheet(vendor: vendor) { event in
                let booking = appState.sendBookingRequest(vendor: vendor, event: event)
                confirmedBooking = booking
                bookingConfirmed = true
                showBookingSheet = false
            }
        }
        .sheet(isPresented: $bookingConfirmed) {
            if let booking = confirmedBooking {
                BookingConfirmationSheet(booking: booking)
            }
        }
    }

    private var vendorHero: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 0)
                .fill(Color(.systemGray6))
                .frame(height: 240)

            Image(systemName: vendor.category.icon)
                .font(.system(size: 64))
                .foregroundStyle(.tertiary)

            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Text(vendor.rating + " ★")
                        .font(.subheadline.bold())
                        .padding(.vertical, 6)
                        .padding(.horizontal, 12)
                        .background(.ultraThinMaterial)
                        .clipShape(Capsule())
                        .padding(16)
                }
            }
        }
    }

    private var vendorInfo: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(vendor.name)
                        .font(.title2.bold())
                    Text("\(vendor.category.title) · \(vendor.city)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            Text(vendor.description)
                .font(.body)
                .foregroundStyle(.secondary)
                .lineSpacing(3)

            HStack(spacing: 8) {
                Label("\(vendorReviews.count) reviews", systemImage: "star.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("·").foregroundStyle(.tertiary)
                Label(vendor.city, systemImage: "mappin.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 16)
    }

    private var servicesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Services & Pricing")
                .font(.headline)
                .padding(.horizontal, 16)

            VStack(spacing: 10) {
                ForEach(vendor.services) { service in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(service.name).font(.subheadline.weight(.medium))
                            Text(service.description).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("$\(service.price)")
                            .font(.subheadline.weight(.bold))
                    }
                    .padding(14)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal, 16)
                }
            }
        }
    }

    private var reviewsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Reviews")
                    .font(.headline)
                Spacer()
                if !vendorReviews.isEmpty {
                    Text(vendor.rating + " ★")
                        .font(.subheadline.weight(.semibold))
                }
            }
            .padding(.horizontal, 16)

            if vendorReviews.isEmpty {
                Text("No reviews yet. Be the first to review!")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
            } else {
                ForEach(vendorReviews) { review in
                    ReviewCard(review: review)
                        .padding(.horizontal, 16)
                }
            }
        }
    }

    private var bookingBar: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(vendor.price)
                        .font(.subheadline.weight(.bold))
                    Text("Escrow payment · Safe")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    showBookingSheet = true
                } label: {
                    Text("Book Now")
                        .font(.headline)
                        .padding(.horizontal, 28)
                        .padding(.vertical, 14)
                        .background(Color.black)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color(.systemBackground))
        }
    }
}

// MARK: - Booking Request Sheet

struct BookingRequestSheet: View {
    let vendor: Vendor
    let onBook: (EventDetails) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var event = EventDetails()

    var body: some View {
        NavigationStack {
            Form {
                Section("Your Event") {
                    Picker("Event Type", selection: $event.eventType) {
                        ForEach(EventType.allCases) { type in
                            Text(type.title).tag(type)
                        }
                    }
                    DatePicker("Date & Time", selection: $event.date, in: Date()..., displayedComponents: [.date, .hourAndMinute])
                    Stepper("Guests: \(event.guestCount)", value: $event.guestCount, in: 5...500, step: 5)
                    TextField("City", text: $event.city)
                }

                Section("Payment Info") {
                    HStack {
                        Text("Vendor base price")
                        Spacer()
                        Text("$\(vendor.basePrice)")
                    }
                    HStack {
                        Text("Service fee (10%)")
                        Spacer()
                        Text("$\(Int(Double(vendor.basePrice) * 0.1))")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Total")
                            .font(.headline)
                        Spacer()
                        Text("$\(Int(Double(vendor.basePrice) * 1.1))")
                            .font(.headline)
                    }
                }

                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Payment held in escrow", systemImage: "lock.shield.fill")
                            .font(.subheadline.weight(.medium))
                        Text("Your payment is held securely. The vendor gets paid only after your event is completed successfully.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Button {
                        onBook(event)
                    } label: {
                        Text("Send Booking Request")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .navigationTitle("Request Booking")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Booking Confirmation

struct BookingConfirmationSheet: View {
    let booking: Booking
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(Color(.systemGray6))
                        .frame(width: 100, height: 100)
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 52))
                        .foregroundStyle(.black)
                }

                VStack(spacing: 8) {
                    Text("Request Sent!")
                        .font(.title.bold())
                    Text("Your booking request to \(booking.vendor.name) has been sent. You'll be notified when they respond.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                }
            }

            VStack(spacing: 10) {
                HStack {
                    Text("Vendor")
                    Spacer()
                    Text(booking.vendor.name).foregroundStyle(.secondary)
                }
                Divider()
                HStack {
                    Text("Event")
                    Spacer()
                    Text(booking.event.eventType.title).foregroundStyle(.secondary)
                }
                Divider()
                HStack {
                    Text("Status")
                    Spacer()
                    BookingStatusBadge(status: booking.status)
                }
                Divider()
                HStack {
                    Text("Total (held)")
                    Spacer()
                    Text("$\(booking.totalAmount)").foregroundStyle(.secondary)
                }
            }
            .padding(16)
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal, 24)

            VStack(spacing: 12) {
                HStack(spacing: 10) {
                    Image(systemName: "lock.shield.fill")
                        .foregroundStyle(.secondary)
                    Text("Payment held in escrow until your event is complete.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Button {
                dismiss()
            } label: {
                Text("Done")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(Color.black)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 30)
        }
    }
}

// MARK: - Bookings Tab

struct BookingsView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedFilter: BookingStatus? = nil

    var filteredBookings: [Booking] {
        guard let filter = selectedFilter else { return appState.bookings }
        return appState.bookings.filter { $0.status == filter }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if appState.bookings.isEmpty {
                    emptyState
                } else {
                    filterBar
                    bookingList
                }
            }
            .navigationTitle("Bookings")
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Spacer()
            Image(systemName: "calendar.badge.clock")
                .font(.system(size: 52))
                .foregroundStyle(.tertiary)
            Text("No bookings yet")
                .font(.headline)
            Text("Your vendor requests and confirmed events will appear here.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            Spacer()
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(title: "All", isSelected: selectedFilter == nil) {
                    selectedFilter = nil
                }
                ForEach(BookingStatus.allCases) { status in
                    FilterChip(title: status.title, isSelected: selectedFilter == status) {
                        selectedFilter = status
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
    }

    private var bookingList: some View {
        List {
            ForEach(filteredBookings) { booking in
                NavigationLink { BookingDetailView(booking: booking) } label: {
                    BookingRow(booking: booking)
                }
            }
        }
        .listStyle(.plain)
    }
}

struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .padding(.vertical, 8)
                .padding(.horizontal, 14)
                .background(isSelected ? Color.black : Color(.systemGray6))
                .foregroundStyle(isSelected ? .white : .primary)
                .clipShape(Capsule())
        }
    }
}

struct BookingRow: View {
    let booking: Booking

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemGray6))
                    .frame(width: 52, height: 52)
                Image(systemName: booking.vendor.category.icon)
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(booking.vendor.name)
                    .font(.subheadline.weight(.semibold))
                Text(booking.event.eventType.title + " · " + booking.event.date.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                BookingStatusBadge(status: booking.status)
            }
            Spacer()
            Text("$\(booking.totalAmount)")
                .font(.subheadline.weight(.bold))
        }
        .padding(.vertical, 6)
    }
}

struct BookingDetailView: View {
    @EnvironmentObject var appState: AppState
    let booking: Booking
    @State private var showDisputeSheet = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                statusCard
                vendorCard
                eventDetailsCard
                paymentCard
                actionButtons
            }
            .padding(16)
            .padding(.bottom, 30)
        }
        .navigationTitle("Booking Details")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showDisputeSheet) {
            DisputeSheet(booking: booking)
        }
    }

    private var statusCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text("Booking Status")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                BookingStatusBadge(status: booking.status)
            }
            Spacer()
            Text("#\(booking.id.prefix(6).uppercased())")
                .font(.caption.monospaced())
                .foregroundStyle(.tertiary)
        }
        .padding(16)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var vendorCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Vendor").font(.caption).foregroundStyle(.secondary)
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(.systemGray5))
                        .frame(width: 50, height: 50)
                    Image(systemName: booking.vendor.category.icon)
                        .foregroundStyle(.secondary)
                }
                VStack(alignment: .leading) {
                    Text(booking.vendor.name).font(.headline)
                    Text(booking.vendor.category.title).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Text(booking.vendor.rating + " ★")
                    .font(.caption.bold())
            }
        }
        .padding(16)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var eventDetailsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Event Details").font(.caption).foregroundStyle(.secondary)
            VStack(spacing: 8) {
                DetailRow(label: "Type", value: booking.event.eventType.title)
                Divider()
                DetailRow(label: "Date", value: booking.event.date.formatted(date: .long, time: .shortened))
                Divider()
                DetailRow(label: "Guests", value: "\(booking.event.guestCount)")
                Divider()
                DetailRow(label: "City", value: booking.event.city)
            }
        }
        .padding(16)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var paymentCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Payment").font(.caption).foregroundStyle(.secondary)
            VStack(spacing: 8) {
                DetailRow(label: "Amount", value: "$\(booking.totalAmount)")
                Divider()
                HStack {
                    Label("Held in escrow", systemImage: "lock.shield.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("Safe").font(.caption.weight(.semibold))
                        .padding(4)
                        .padding(.horizontal, 6)
                        .background(Color.green.opacity(0.15))
                        .foregroundStyle(.green)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }
        }
        .padding(16)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var actionButtons: some View {
        VStack(spacing: 10) {
            if booking.status == .completed {
                NavigationLink {
                    WriteReviewView(vendor: booking.vendor)
                } label: {
                    Text("Write a Review")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Color.black)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }

            if booking.status != .cancelled && booking.status != .completed {
                Button {
                    showDisputeSheet = true
                } label: {
                    Text("Open Dispute")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Color(.systemGray6))
                        .foregroundStyle(.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }
        }
    }
}

struct DetailRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label).font(.subheadline).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.subheadline.weight(.medium))
        }
    }
}

struct BookingStatusBadge: View {
    let status: BookingStatus

    var body: some View {
        Text(status.title)
            .font(.caption.weight(.semibold))
            .padding(.vertical, 4)
            .padding(.horizontal, 10)
            .background(status.backgroundColor)
            .foregroundStyle(status.textColor)
            .clipShape(Capsule())
    }
}

// MARK: - Dispute Sheet

struct DisputeSheet: View {
    let booking: Booking
    @Environment(\.dismiss) private var dismiss
    @State private var reason = ""
    @State private var submitted = false

    var body: some View {
        NavigationStack {
            if submitted {
                VStack(spacing: 20) {
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 52))
                        .foregroundStyle(.black)
                    Text("Dispute Submitted")
                        .font(.title2.bold())
                    Text("Our team will review your dispute and contact you within 24–48 hours.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    Spacer()
                    Button { dismiss() } label: {
                        Text("Close")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(Color.black)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 30)
                }
            } else {
                Form {
                    Section("Reason for Dispute") {
                        TextEditor(text: $reason)
                            .frame(minHeight: 120)
                    }
                    Section("What happens next") {
                        Text("Our team will review the dispute. If valid, we'll refund your payment. If the vendor completed the service, they'll receive payment.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Section {
                        Button {
                            submitted = true
                        } label: {
                            Text("Submit Dispute")
                                .foregroundStyle(.red)
                        }
                        .disabled(reason.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
                .navigationTitle("Open Dispute")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                }
            }
        }
    }
}

// MARK: - Messages Tab

struct MessagesView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        NavigationStack {
            if appState.messages.isEmpty {
                VStack(spacing: 14) {
                    Spacer()
                    Image(systemName: "bubble.left.and.bubble.right")
                        .font(.system(size: 52))
                        .foregroundStyle(.tertiary)
                    Text("No messages yet")
                        .font(.headline)
                    Text("Chat with vendors after sending a booking request.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    Spacer()
                }
                .navigationTitle("Messages")
            } else {
                List(appState.messages) { msg in
                    NavigationLink { ChatView(message: msg) } label: {
                        MessageRow(message: msg)
                    }
                }
                .listStyle(.plain)
                .navigationTitle("Messages")
            }
        }
    }
}

struct MessageRow: View {
    let message: Message

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(.systemGray6))
                    .frame(width: 52, height: 52)
                Image(systemName: message.vendorCategory.icon)
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(message.vendorName)
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Text(message.timestamp.formatted(.relative(presentation: .numeric)))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text(message.lastMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            if message.unread {
                Circle()
                    .fill(Color.black)
                    .frame(width: 8, height: 8)
            }
        }
        .padding(.vertical, 4)
    }
}

struct ChatView: View {
    @EnvironmentObject var appState: AppState
    let message: Message
    @State private var newMessage = ""
    @State private var thread: [ChatMessage]

    init(message: Message) {
        self.message = message
        _thread = State(initialValue: message.thread)
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(thread) { msg in
                            ChatBubble(chatMessage: msg)
                                .id(msg.id)
                        }
                    }
                    .padding(16)
                    .padding(.bottom, 10)
                }
                .onChange(of: thread.count) { _, _ in
                    withAnimation {
                        proxy.scrollTo(thread.last?.id, anchor: .bottom)
                    }
                }
            }

            Divider()
            HStack(spacing: 10) {
                TextField("Message…", text: $newMessage)
                    .textFieldStyle(.roundedBorder)

                Button {
                    guard !newMessage.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                    let msg = ChatMessage(id: UUID().uuidString, text: newMessage, isFromUser: true, timestamp: Date())
                    thread.append(msg)
                    newMessage = ""

                    DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                        let reply = ChatMessage(id: UUID().uuidString, text: "Thanks for your message! We'll get back to you shortly.", isFromUser: false, timestamp: Date())
                        thread.append(reply)
                    }
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(newMessage.isEmpty ? .secondary : Color.black)
                }
                .disabled(newMessage.isEmpty)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color(.systemBackground))
        }
        .navigationTitle(message.vendorName)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ChatBubble: View {
    let chatMessage: ChatMessage

    var body: some View {
        HStack {
            if chatMessage.isFromUser { Spacer(minLength: 40) }
            VStack(alignment: chatMessage.isFromUser ? .trailing : .leading, spacing: 4) {
                Text(chatMessage.text)
                    .font(.subheadline)
                    .padding(.vertical, 10)
                    .padding(.horizontal, 14)
                    .background(chatMessage.isFromUser ? Color.black : Color(.systemGray6))
                    .foregroundStyle(chatMessage.isFromUser ? .white : .primary)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                Text(chatMessage.timestamp.formatted(.dateTime.hour().minute()))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            if !chatMessage.isFromUser { Spacer(minLength: 40) }
        }
    }
}

// MARK: - Profile Tab

struct ProfileView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        ZStack {
                            Circle()
                                .fill(Color(.systemGray6))
                                .frame(width: 60, height: 60)
                            Text(appState.currentUser?.name.prefix(1) ?? "?")
                                .font(.title2.bold())
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(appState.currentUser?.name ?? "Guest")
                                .font(.headline)
                            Text(appState.currentUser?.email ?? "")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(appState.currentUser?.role.title ?? "")
                                .font(.caption.weight(.semibold))
                                .padding(.vertical, 2)
                                .padding(.horizontal, 8)
                                .background(Color(.systemGray6))
                                .clipShape(Capsule())
                        }
                    }
                    .padding(.vertical, 6)
                }

                Section("Account") {
                    NavigationLink { ScreenTemplate(title: "Edit Profile") } label: {
                        Label("Edit Profile", systemImage: "person")
                    }
                    NavigationLink { VendorOnboardingView() } label: {
                        Label("Become a Vendor", systemImage: "briefcase")
                    }
                }

                Section("Finances") {
                    NavigationLink { ScreenTemplate(title: "Payment Methods") } label: {
                        Label("Payment Methods", systemImage: "creditcard")
                    }
                    NavigationLink { ScreenTemplate(title: "Transaction History") } label: {
                        Label("Transaction History", systemImage: "doc.text")
                    }
                }

                Section("Support") {
                    NavigationLink { ScreenTemplate(title: "Help Center") } label: {
                        Label("Help Center", systemImage: "questionmark.circle")
                    }
                    NavigationLink { ScreenTemplate(title: "Report a Problem") } label: {
                        Label("Report a Problem", systemImage: "exclamationmark.bubble")
                    }
                }

                Section("Legal") {
                    NavigationLink { ScreenTemplate(title: "Terms & Policies") } label: {
                        Label("Terms & Policies", systemImage: "doc.plaintext")
                    }
                    NavigationLink { ScreenTemplate(title: "Privacy Policy") } label: {
                        Label("Privacy Policy", systemImage: "hand.raised")
                    }
                }

                Section {
                    Button(role: .destructive) { } label: {
                        Label("Log Out", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                }
            }
            .navigationTitle("Profile")
        }
    }
}

// MARK: - Vendor Onboarding

struct VendorOnboardingView: View {
    @State private var businessName = ""
    @State private var category: VendorCategory = .catering
    @State private var city = "Weslaco"
    @State private var description = ""
    @State private var basePrice = ""
    @State private var submitted = false

    var body: some View {
        if submitted {
            VStack(spacing: 20) {
                Spacer()
                Image(systemName: "briefcase.fill")
                    .font(.system(size: 52))
                Text("Application Submitted!")
                    .font(.title2.bold())
                Text("We'll review your business profile and notify you within 2–3 business days.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                Spacer()
            }
        } else {
            Form {
                Section("Business Info") {
                    TextField("Business Name", text: $businessName)
                    Picker("Category", selection: $category) {
                        ForEach(VendorCategory.allCases) { cat in
                            Label(cat.title, systemImage: cat.icon).tag(cat)
                        }
                    }
                    TextField("City", text: $city)
                }

                Section("Description") {
                    TextEditor(text: $description)
                        .frame(minHeight: 100)
                }

                Section("Pricing") {
                    HStack {
                        Text("Starting at $")
                        TextField("Price", text: $basePrice)
                            .keyboardType(.numberPad)
                    }
                }

                Section {
                    Button {
                        submitted = true
                    } label: {
                        Text("Submit Application")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(businessName.isEmpty)
                }
            }
            .navigationTitle("Become a Vendor")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - Reviews

struct WriteReviewView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    let vendor: Vendor
    @State private var rating = 5
    @State private var comment = ""
    @State private var submitted = false

    var body: some View {
        NavigationStack {
            if submitted {
                VStack(spacing: 20) {
                    Spacer()
                    Image(systemName: "star.fill")
                        .font(.system(size: 52))
                        .foregroundStyle(.black)
                    Text("Review Posted!")
                        .font(.title2.bold())
                    Text("Thank you for your feedback.")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button { dismiss() } label: {
                        Text("Done")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(Color.black)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 30)
                }
            } else {
                Form {
                    Section("Rating") {
                        HStack(spacing: 8) {
                            ForEach(1...5, id: \.self) { star in
                                Image(systemName: star <= rating ? "star.fill" : "star")
                                    .font(.title2)
                                    .foregroundStyle(.black)
                                    .onTapGesture { rating = star }
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    Section("Your Review") {
                        TextEditor(text: $comment)
                            .frame(minHeight: 120)
                    }

                    Section {
                        Button {
                            let review = Review(
                                id: UUID().uuidString,
                                vendorId: vendor.id,
                                authorName: "Jose",
                                rating: rating,
                                comment: comment,
                                date: Date()
                            )
                            appState.reviews.insert(review, at: 0)
                            submitted = true
                        } label: {
                            Text("Post Review")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                        }
                        .disabled(comment.isEmpty)
                    }
                }
                .navigationTitle("Write a Review")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                }
            }
        }
    }
}

struct ReviewCard: View {
    let review: Review

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 2) {
                    ForEach(1...5, id: \.self) { star in
                        Image(systemName: star <= review.rating ? "star.fill" : "star")
                            .font(.caption)
                            .foregroundStyle(.black)
                    }
                }
                Spacer()
                Text(review.date.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            Text(review.authorName)
                .font(.subheadline.weight(.semibold))

            Text(review.comment)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

// MARK: - Components

struct CategoryChip: View {
    let category: VendorCategory
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: category.icon)
                Text(category.title)
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(isSelected ? .white : .primary)
            .padding(.vertical, 10)
            .padding(.horizontal, 14)
            .background(isSelected ? Color.black : Color(.systemGray6))
            .clipShape(Capsule())
        }
    }
}

struct VendorCard: View {
    let vendor: Vendor

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 18)
                    .fill(Color(.systemGray6))
                    .frame(height: 160)

                Image(systemName: vendor.category.icon)
                    .font(.system(size: 44))
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity, maxHeight: 160)

                Text(vendor.rating + " ★")
                    .font(.caption.bold())
                    .padding(.vertical, 6)
                    .padding(.horizontal, 10)
                    .background(Color(.systemBackground))
                    .clipShape(Capsule())
                    .padding(10)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(vendor.name)
                    .font(.headline)
                Text("\(vendor.category.title) · \(vendor.city)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(vendor.price)
                    .font(.subheadline.weight(.semibold))
            }
            .padding(.horizontal, 4)
        }
        .foregroundStyle(.primary)
    }
}

// MARK: - Settings

struct SettingsPrivacyView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            Section("Account") {
                NavigationLink("Account") { ScreenTemplate(title: "Account") }
                NavigationLink("Switch Account") { ScreenTemplate(title: "Switch Account") }
                Button("Log Out", role: .destructive) { dismiss() }
            }
            Section("Security") {
                NavigationLink("Security & Permissions") { ScreenTemplate(title: "Security") }
            }
            Section("Support") {
                NavigationLink("Report a Problem") { ScreenTemplate(title: "Report a Problem") }
                NavigationLink("Help Center") { ScreenTemplate(title: "Help Center") }
            }
            Section("Legal") {
                NavigationLink("Terms & Policies") { ScreenTemplate(title: "Terms & Policies") }
            }
        }
        .navigationTitle("Settings")
    }
}

struct ScreenTemplate: View {
    let title: String

    var body: some View {
        VStack(spacing: 12) {
            Text(title).font(.title.bold())
            Text("Coming soon").foregroundStyle(.secondary)
            Spacer()
        }
        .padding()
        .navigationTitle(title)
    }
}

// MARK: - Models

struct EventDetails {
    var eventType: EventType = .birthday
    var date: Date = Calendar.current.date(byAdding: .month, value: 1, to: Date()) ?? Date()
    var guestCount: Int = 50
    var city: String = "Weslaco"
    var budget: Double = 1000
    var selectedServices: Set<VendorCategory> = [.catering, .bakery, .decor]
}

struct AppUser: Identifiable {
    let id: String
    let name: String
    let email: String
    let role: UserRole
}

enum UserRole {
    case customer, vendor, admin
    var title: String {
        switch self {
        case .customer: return "Customer"
        case .vendor: return "Vendor"
        case .admin: return "Admin"
        }
    }
}

struct Vendor: Identifiable, Hashable {
    let id: String
    let name: String
    let category: VendorCategory
    let city: String
    let price: String
    let rating: String
    let description: String
    let basePrice: Int
    let services: [VendorService]

    static func == (lhs: Vendor, rhs: Vendor) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    static let sample: [Vendor] = [
        .init(id: "v1", name: "RGV Taquiza Co.", category: .catering, city: "Weslaco", price: "Starting at $12/plate", rating: "4.8", description: "Tacos, rice, beans, drinks, and full setup for parties and family events. We serve up to 500 guests.", basePrice: 350, services: [
            .init(id: "s1", name: "Taquiza for 50", description: "Tacos, rice & beans for 50 guests", price: 350),
            .init(id: "s2", name: "Taquiza for 100", description: "Tacos, rice & beans for 100 guests", price: 650),
            .init(id: "s3", name: "Full Setup & Staff", description: "Staff, equipment, cleanup", price: 150)
        ]),
        .init(id: "v2", name: "Sweet Bella Cakes", category: .bakery, city: "McAllen", price: "Cakes from $85", rating: "4.7", description: "Custom cakes, cupcakes, dessert tables, and themed party sweets. All made from scratch.", basePrice: 150, services: [
            .init(id: "s4", name: "Custom 2-Tier Cake", description: "Feeds ~50 guests", price: 150),
            .init(id: "s5", name: "Cupcake Tower (50pcs)", description: "Custom flavors & design", price: 95),
            .init(id: "s6", name: "Dessert Table", description: "Full dessert spread for parties", price: 280)
        ]),
        .init(id: "v3", name: "Fiesta Balloons RGV", category: .decor, city: "Edinburg", price: "Balloon arches from $120", rating: "4.9", description: "Balloon walls, centerpieces, arches, and full party decoration setups. We transform your venue.", basePrice: 200, services: [
            .init(id: "s7", name: "Balloon Arch", description: "10ft organic arch", price: 120),
            .init(id: "s8", name: "Balloon Wall", description: "6x6ft backdrop wall", price: 200),
            .init(id: "s9", name: "Full Decor Package", description: "Arch + wall + centerpieces", price: 450)
        ]),
        .init(id: "v4", name: "DJ Leo Mix", category: .music, city: "Mission", price: "From $300/event", rating: "4.6", description: "DJ services for birthdays, quinceañeras, weddings, and graduation parties. 10+ years experience.", basePrice: 300, services: [
            .init(id: "s10", name: "3-Hour DJ Set", description: "Music + MC services", price: 300),
            .init(id: "s11", name: "5-Hour DJ Set", description: "Music + MC + lighting", price: 500),
            .init(id: "s12", name: "Lighting Add-on", description: "LED uplighting package", price: 150)
        ]),
        .init(id: "v5", name: "Party Rentals 956", category: .rentals, city: "Mercedes", price: "Tables & chairs from $75", rating: "4.5", description: "Tables, chairs, tents, jumpers, and event rental equipment. Delivery and pickup included.", basePrice: 200, services: [
            .init(id: "s13", name: "Table & Chair Set (10)", description: "10 tables + 100 chairs", price: 200),
            .init(id: "s14", name: "Party Tent 20x20", description: "With sidewalls and lighting", price: 350),
            .init(id: "s15", name: "Linen Package", description: "100 linens, color of choice", price: 120)
        ]),
        .init(id: "v6", name: "Golden Moments Photo", category: .photography, city: "Harlingen", price: "Packages from $250", rating: "4.8", description: "Photography for parties, weddings, quinceañeras, and family events. Online gallery included.", basePrice: 400, services: [
            .init(id: "s16", name: "3-Hour Photo", description: "Online gallery + 200 edits", price: 250),
            .init(id: "s17", name: "Full Day Coverage", description: "8 hours + full gallery", price: 750),
            .init(id: "s18", name: "Photo + Video Combo", description: "4 hours, highlight reel", price: 900)
        ]),
        .init(id: "v7", name: "RGV Fun Jumpers", category: .entertainment, city: "Pharr", price: "Jumpers from $95", rating: "4.4", description: "Jumpers, water slides, games, and party entertainment rentals for all ages. Free delivery in RGV.", basePrice: 150, services: [
            .init(id: "s19", name: "Bounce House", description: "6hr rental, free delivery", price: 95),
            .init(id: "s20", name: "Water Slide", description: "Large 20ft water slide", price: 175),
            .init(id: "s21", name: "Combo Unit", description: "Bounce + slide + pool", price: 225)
        ]),
        .init(id: "v8", name: "The Garden Venue", category: .venues, city: "McAllen", price: "Venue from $600", rating: "4.7", description: "Outdoor event venue for birthdays, showers, small weddings, and family parties. Capacity up to 200.", basePrice: 800, services: [
            .init(id: "s22", name: "4-Hour Rental", description: "Up to 100 guests", price: 600),
            .init(id: "s23", name: "Full Day Rental", description: "Up to 200 guests, 8 hours", price: 1100),
            .init(id: "s24", name: "Premium Package", description: "Venue + tables/chairs + linens", price: 1500)
        ])
    ]
}

struct VendorService: Identifiable {
    let id: String
    let name: String
    let description: String
    let price: Int
}

struct Booking: Identifiable {
    let id: String
    let vendor: Vendor
    let event: EventDetails
    var status: BookingStatus
    let createdAt: Date
    let totalAmount: Int

    static let samples: [Booking] = [
        Booking(
            id: UUID().uuidString,
            vendor: Vendor.sample[0],
            event: EventDetails(),
            status: .confirmed,
            createdAt: Date().addingTimeInterval(-86400 * 3),
            totalAmount: 385
        ),
        Booking(
            id: UUID().uuidString,
            vendor: Vendor.sample[1],
            event: {
                var e = EventDetails()
                e.eventType = .quince
                return e
            }(),
            status: .pending,
            createdAt: Date().addingTimeInterval(-3600),
            totalAmount: 165
        ),
        Booking(
            id: UUID().uuidString,
            vendor: Vendor.sample[3],
            event: {
                var e = EventDetails()
                e.eventType = .graduation
                return e
            }(),
            status: .completed,
            createdAt: Date().addingTimeInterval(-86400 * 10),
            totalAmount: 330
        )
    ]
}

enum BookingStatus: String, CaseIterable, Identifiable {
    case pending, confirmed, completed, cancelled

    var id: String { rawValue }
    var title: String {
        switch self {
        case .pending: return "Pending"
        case .confirmed: return "Confirmed"
        case .completed: return "Completed"
        case .cancelled: return "Cancelled"
        }
    }
    var backgroundColor: Color {
        switch self {
        case .pending: return Color.orange.opacity(0.15)
        case .confirmed: return Color.blue.opacity(0.12)
        case .completed: return Color.green.opacity(0.12)
        case .cancelled: return Color.red.opacity(0.12)
        }
    }
    var textColor: Color {
        switch self {
        case .pending: return .orange
        case .confirmed: return .blue
        case .completed: return .green
        case .cancelled: return .red
        }
    }
}

struct Message: Identifiable {
    let id: String
    let vendorId: String
    let vendorName: String
    let vendorCategory: VendorCategory
    let lastMessage: String
    let timestamp: Date
    var unread: Bool
    var thread: [ChatMessage]

    static let samples: [Message] = [
        Message(
            id: UUID().uuidString,
            vendorId: "v1",
            vendorName: "RGV Taquiza Co.",
            vendorCategory: .catering,
            lastMessage: "Your booking for June 14 has been confirmed!",
            timestamp: Date().addingTimeInterval(-1800),
            unread: true,
            thread: [
                ChatMessage(id: UUID().uuidString, text: "Hi! I'd like to book you for my birthday on June 14.", isFromUser: true, timestamp: Date().addingTimeInterval(-3600)),
                ChatMessage(id: UUID().uuidString, text: "Great! We have availability. Confirming your booking for June 14.", isFromUser: false, timestamp: Date().addingTimeInterval(-1800))
            ]
        )
    ]
}

struct ChatMessage: Identifiable {
    let id: String
    let text: String
    let isFromUser: Bool
    let timestamp: Date
}

struct Review: Identifiable {
    let id: String
    let vendorId: String
    let authorName: String
    let rating: Int
    let comment: String
    let date: Date

    static let samples: [Review] = [
        Review(id: "r1", vendorId: "v1", authorName: "Maria G.", rating: 5, comment: "Amazing taquiza! Everyone loved the food. Super professional and on time.", date: Date().addingTimeInterval(-86400 * 7)),
        Review(id: "r2", vendorId: "v1", authorName: "Carlos M.", rating: 5, comment: "Best taquiza in the RGV. Will definitely book again for my daughter's quinceañera.", date: Date().addingTimeInterval(-86400 * 14)),
        Review(id: "r3", vendorId: "v2", authorName: "Ana R.", rating: 5, comment: "Beautiful custom cake. Exactly what I asked for. Tasted incredible!", date: Date().addingTimeInterval(-86400 * 5)),
        Review(id: "r4", vendorId: "v4", authorName: "Luis P.", rating: 4, comment: "DJ Leo was great, kept the party going all night. Highly recommend!", date: Date().addingTimeInterval(-86400 * 20))
    ]
}

enum VendorCategory: String, CaseIterable, Identifiable, Hashable {
    case catering, bakery, decor, music, rentals, photography, entertainment, venues

    var id: String { rawValue }
    var title: String {
        switch self {
        case .catering: return "Catering"
        case .bakery: return "Cakes"
        case .decor: return "Balloons & Decor"
        case .music: return "DJs & Music"
        case .rentals: return "Tables & Rentals"
        case .photography: return "Photography"
        case .entertainment: return "Entertainment"
        case .venues: return "Venues"
        }
    }
    var icon: String {
        switch self {
        case .catering: return "fork.knife"
        case .bakery: return "birthday.cake.fill"
        case .decor: return "balloon.2.fill"
        case .music: return "music.note"
        case .rentals: return "chair.lounge.fill"
        case .photography: return "camera.fill"
        case .entertainment: return "gamecontroller.fill"
        case .venues: return "house.fill"
        }
    }
}

enum EventType: String, CaseIterable, Identifiable, Hashable {
    case birthday, quince, wedding, graduation, babyShower, familyParty

    var id: String { rawValue }
    var title: String {
        switch self {
        case .birthday: return "Birthday Party"
        case .quince: return "Quinceañera"
        case .wedding: return "Wedding"
        case .graduation: return "Graduation"
        case .babyShower: return "Baby Shower"
        case .familyParty: return "Family Party"
        }
    }
    var emoji: String {
        switch self {
        case .birthday: return "🎂"
        case .quince: return "👑"
        case .wedding: return "💍"
        case .graduation: return "🎓"
        case .babyShower: return "🍼"
        case .familyParty: return "🏠"
        }
    }
}

// MARK: - Preview

#Preview {
    ContentView()
        .environmentObject(AppState())
        .preferredColorScheme(.light)
}
