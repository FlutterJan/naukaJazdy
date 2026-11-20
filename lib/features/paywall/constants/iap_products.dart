/// Stałe identyfikatory produktów App Store Connect / Google Play Console
/// oraz domyślne parametry oferty PL używane jako bezpieczny fallback offline.
abstract final class IapProducts {
  /// Identyfikator subskrypcji miesięcznej odnawialnej (7,99 PLN / mies.).
  static const String monthlyId = 'prawko_pro_monthly';

  /// Identyfikator subskrypcji kwartalnej odnawialnej (19,99 PLN / 3 mies.).
  static const String quarterlyId = 'prawko_pro_quarterly';

  /// Identyfikator zakupu jednorazowego bezterminowego (non-consumable – 29,99 PLN).
  static const String lifetimeId = 'prawko_pro_lifetime';

  /// Identyfikator grupy subskrypcyjnej w App Store Connect (`Products.storekit`).
  static const String subscriptionGroupId = 'prawko_pro_group';

  /// Kompletny zestaw ID produktów pobieranych przez `queryProductDetails`.
  static const Set<String> allProductIds = <String>{
    monthlyId,
    quarterlyId,
    lifetimeId,
  };

  /// Identyfikatory automatycznie odnawialnych subskrypcji App Store / Google Play.
  static const Set<String> subscriptionProductIds = <String>{
    monthlyId,
    quarterlyId,
  };

  /// Domyślny kod waluty dla bezpiecznego fallbacku offline na rynku polskim.
  static const String fallbackCurrencyCode = 'PLN';

  /// Czy dany [productId] należy do katalogu produktów Nauka Jazdy PRO.
  static bool isKnownProductId(String productId) =>
      allProductIds.contains(productId.trim());

  /// Czy dany [productId] jest odnawialną subskrypcją (`true`) czy zakupem jednorazowym (`false`).
  static bool isSubscriptionProductId(String productId) =>
      subscriptionProductIds.contains(productId.trim());
}
