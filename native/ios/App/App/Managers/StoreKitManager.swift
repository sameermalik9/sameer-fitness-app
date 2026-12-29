import Foundation
import StoreKit

/// StoreKit 2 subscription / purchase skeleton.
///
/// Before this does anything real:
///  1. App Store Connect > your app > Subscriptions / In-App Purchases:
///     create the products below (replace the placeholder IDs everywhere).
///  2. Sign the Paid Applications agreement + banking/tax, or products
///     return empty even in TestFlight.
///  3. Add a StoreKit Configuration file in Xcode for local testing.
///  4. App Review needs: Restore Purchases button, subscription terms +
///     privacy policy links next to the paywall, and the free tier must
///     stay genuinely usable (Guideline 3.1.2).
///
/// Suggested split (see ../APP-STORE-CHECKLIST.md): core logging free;
/// Pro = form-guide library, programs, cloud sync, widgets.
@MainActor
final class StoreKitManager: ObservableObject {
    static let shared = StoreKitManager()

    /// TODO: replace with product IDs created in App Store Connect.
    static let productIDs: [String] = [
        "com.example.sameerfitness.pro.monthly",
        "com.example.sameerfitness.pro.yearly",
        "com.example.sameerfitness.pro.lifetime",
    ]

    @Published private(set) var products: [Product] = []
    @Published private(set) var purchasedProductIDs: Set<String> = []
    @Published private(set) var isLoading = false

    var isPro: Bool { !purchasedProductIDs.isEmpty }

    private var transactionListener: Task<Void, Never>?

    private init() {
        // Listen for renewals, refunds, Ask-to-Buy approvals, and purchases
        // made on other devices for the whole life of the app.
        transactionListener = listenForTransactions()
        Task { await refreshEntitlements() }
    }

    deinit { transactionListener?.cancel() }

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let loaded = try await Product.products(for: Self.productIDs)
            // Cheapest first; lifetime (non-consumable) naturally sorts last
            // by price in practice — sort explicitly if that changes.
            products = loaded.sorted { $0.price < $1.price }
        } catch {
            products = []
        }
    }

    enum PurchaseOutcome {
        case purchased, cancelled, pending, failed(String)
    }

    func purchase(_ product: Product) async -> PurchaseOutcome {
        do {
            switch try await product.purchase() {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await refreshEntitlements()
                await transaction.finish()
                return .purchased
            case .userCancelled:
                return .cancelled
            case .pending:
                return .pending // e.g. Ask to Buy; entitlement arrives via listener
            @unknown default:
                return .failed("Unknown purchase result.")
            }
        } catch {
            return .failed(error.localizedDescription)
        }
    }

    func purchase(productID: String) async -> PurchaseOutcome {
        if products.isEmpty { await loadProducts() }
        guard let product = products.first(where: { $0.id == productID }) else {
            return .failed("Product not found. Check App Store Connect product IDs.")
        }
        return await purchase(product)
    }

    /// "Restore Purchases" button. Also refreshes entitlements from the
    /// local transaction history (no receipt parsing needed with SK2).
    func restorePurchases() async {
        try? await AppStore.sync()
        await refreshEntitlements()
    }

    func refreshEntitlements() async {
        var owned: Set<String> = []
        for await result in Transaction.currentEntitlements {
            guard let transaction = try? checkVerified(result) else { continue }
            // currentEntitlements already excludes expired/refunded, but be
            // explicit about revocation for safety.
            if transaction.revocationDate == nil {
                owned.insert(transaction.productID)
            }
        }
        purchasedProductIDs = owned
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await result in Transaction.updates {
                guard let self else { return }
                if let transaction = try? await self.checkVerified(result) {
                    await self.refreshEntitlements()
                    await transaction.finish()
                }
            }
        }
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified(_, let error):
            throw error
        case .verified(let safe):
            return safe
        }
    }
}
