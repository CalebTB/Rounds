/// What the phone needs to open Apple's sheet for one group
/// (`start_plus_purchase`). Getting it buys nothing.
///
/// `token` goes to Apple with the purchase, unchanged: it is how the server
/// knows whose purchase it is and for which group. The two ids are the
/// products to ask Apple for; they differ from one of a person's groups to
/// the next.
typedef PassPurchase = ({String token, String yearlyId, String monthlyId});
