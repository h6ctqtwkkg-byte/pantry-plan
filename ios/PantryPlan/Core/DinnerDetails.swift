import Foundation

struct DinnerDetails {
    let minutes: Int
    let description: String
    var familyDinner = false
    var onePan = false

    // Editorial estimates for two portions with thawed ingredients. Allow extra time for larger households.
    private static let original: [String: DinnerDetails] = [
        "fajitas": .init(minutes: 25, description: "Sizzling chicken, peppers and onions in warm tortillas.", onePan: true),
        "burrito-bowls": .init(minutes: 30, description: "Chicken, black beans and sweet corn over rice.", familyDinner: true),
        "fried-rice": .init(minutes: 30, description: "Fluffy eggs, peas and carrots tossed with soy and scallions.", familyDinner: true),
        "quesadillas": .init(minutes: 15, description: "Crisp tortillas with melty cheese, black beans and corn.", familyDinner: true, onePan: true),
        "turkey-penne": .init(minutes: 25, description: "Penne with a savory turkey marinara and shredded cheese.", familyDinner: true),
        "sausage-rice": .init(minutes: 35, description: "Smoked sausage, peppers and kidney beans in Cajun rice.", onePan: true),
        "chicken-quesadillas": .init(minutes: 25, description: "Crisp tortillas filled with chicken, peppers and melted cheese.", familyDinner: true, onePan: true),
        "cajun-chicken-rice": .init(minutes: 35, description: "Cajun-spiced chicken, peppers and rice from one skillet.", onePan: true),
        "chicken-broccoli": .init(minutes: 30, description: "Chicken and broccoli in soy sauce over rice."),
        "chicken-penne": .init(minutes: 30, description: "Bite-size chicken, penne and marinara with cheese.", familyDinner: true),
        "chicken-potatoes": .init(minutes: 45, description: "Roasted chicken, tender potatoes and sweet peppers.", onePan: true),
        "chicken-fried-rice": .init(minutes: 35, description: "Chicken, eggs and vegetables folded into savory fried rice.", familyDinner: true),
        "turkey-tacos": .init(minutes: 20, description: "Mild turkey taco filling with salsa and cheese.", familyDinner: true, onePan: true),
        "turkey-chili": .init(minutes: 35, description: "Tomato chili with ground turkey and two kinds of beans.", onePan: true),
        "spaghetti-meat-sauce": .init(minutes: 25, description: "A weeknight spaghetti with a simple beef tomato sauce.", familyDinner: true),
        "beef-tacos": .init(minutes: 15, description: "Warm flour tortillas with seasoned beef, cheese and salsa.", familyDinner: true, onePan: true),
        "beef-potato-skillet": .init(minutes: 35, description: "Golden potatoes, seasoned beef and corn under melty cheese.", familyDinner: true, onePan: true),
        "beef-broccoli": .init(minutes: 30, description: "Savory ground beef and broccoli served over rice."),
        "bean-rice-bowls": .init(minutes: 25, description: "Black beans, corn, cheese and salsa on fluffy rice.", familyDinner: true),
        "egg-bean-tacos": .init(minutes: 15, description: "Soft scrambled eggs and black beans tucked into warm tortillas.", familyDinner: true),
        "loaded-potatoes": .init(minutes: 20, description: "Microwave-baked potatoes with black beans, cheese and salsa.", familyDinner: true),
        "potato-egg-hash": .init(minutes: 30, description: "Golden potatoes, peppers and eggs with melted cheese.", familyDinner: true, onePan: true),
        "sausage-potatoes": .init(minutes: 45, description: "Smoky sausage, roasted potatoes and sweet peppers.", onePan: true),
        "sausage-penne": .init(minutes: 25, description: "Smoked sausage and penne in a lightly spiced tomato sauce."),
        "turkey-spaghetti": .init(minutes: 25, description: "Ground turkey and chunky tomato sauce tossed with spaghetti.", familyDinner: true),
        "bbq-chicken-sweet-potatoes": .init(minutes: 45, description: "Sticky BBQ chicken thighs with sweet potatoes and green beans.", familyDinner: true, onePan: true),
        "teriyaki-chicken": .init(minutes: 30, description: "Teriyaki-glazed chicken thighs over rice with mixed vegetables.", familyDinner: true),
        "garlic-butter-tilapia": .init(minutes: 30, description: "Flaky garlic-butter tilapia with rice and green beans."),
        "fish-tacos": .init(minutes: 20, description: "Pan-seared tilapia, salsa and sour cream in warm tortillas.", onePan: true),
        "meatball-spaghetti": .init(minutes: 25, description: "Tender meatballs simmered in marinara over spaghetti.", familyDinner: true),
        "bbq-meatball-sliders": .init(minutes: 25, description: "Saucy meatball sliders with mozzarella and a side of green beans.", familyDinner: true),
        "burgers-potatoes": .init(minutes: 45, description: "Skillet cheeseburgers and golden oven potatoes.", familyDinner: true),
        "bbq-beef-sandwiches": .init(minutes: 25, description: "Saucy BBQ beef on soft buns with mixed vegetables.", familyDinner: true),
        "tuna-casserole": .init(minutes: 45, description: "Creamy baked macaroni with tuna, peas and a cheesy top.", familyDinner: true),
        "chicken-broccoli-mac": .init(minutes: 30, description: "Creamy macaroni with tender chicken and broccoli.", familyDinner: true),
        "bean-burritos": .init(minutes: 25, description: "Refried beans, rice and melted cheese in warm tortillas.", familyDinner: true),
        "bacon-potato-skillet": .init(minutes: 35, description: "Crisp bacon, potatoes and eggs from a single skillet.", familyDinner: true, onePan: true),
        "chicken-vegetable-soup": .init(minutes: 35, description: "Chicken, tender macaroni and vegetables in a savory broth.", familyDinner: true, onePan: true),
        "garlic-butter-chicken-penne": .init(minutes: 30, description: "Garlic-butter chicken, broccoli and penne with parmesan.", familyDinner: true),
        "creamy-chicken-rice": .init(minutes: 70, description: "Chicken thighs baked over creamy rice and vegetables.", familyDinner: true, onePan: true),
        "baked-turkey-penne": .init(minutes: 45, description: "Turkey marinara and penne baked under bubbly mozzarella.", familyDinner: true),
        "bacon-mac": .init(minutes: 25, description: "Creamy stovetop macaroni with crisp bacon.", familyDinner: true),
        "sweet-potato-tacos": .init(minutes: 40, description: "Roasted sweet potatoes and black beans with salsa and sour cream.")
    ]

    static let samples = original.merging(ExtraSampleDinners.details) { existing, _ in existing }

    func time(for people: Int) -> Int { minutes + (people > 4 ? 10 : people > 2 ? 5 : 0) }
}
