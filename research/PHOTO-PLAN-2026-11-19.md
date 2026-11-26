# Photo plan: real photos for Pantry Plan

November 19, 2026. The owner chose real photos. They must be of **our recipes, cooked as written**: no stock photos of someone else's version, no AI images, no styling that adds food the recipe doesn't have. That keeps the "no invented recipe photography" rule. Until a dinner has a photo, it keeps its drawing.

## How photos get into the app

- **Built in for everyone:** take pictures of the finished meals with the iPhone Camera app and AirDrop them to the Mac. Put them in one folder and name each file with its dinner ID, such as `fajitas.heic`. Then run:
  ```
  scripts/add-dinner-photos.sh <folder>
  ```
  The importer supports all 67 sample dinners. It checks each name, sizes the image for Xcode, and lists the IDs still missing a photo.
- **On one phone:** in Cook, after marking a dinner cooked, tap **Add a photo of your dinner** to take one or choose one from Photos. It shows only on that phone, labeled "Your photo".

## Five weeks of starter dinners

Each week is five dinners that share groceries, so it fits the app's normal week. Plan any of these weeks by tapping Swap until these five are on the list.

| Week | Dinners (id) |
|---|---|
| 1 · Tex-Mex | Sheet-pan chicken fajitas (`fajitas`), Chicken and black bean burrito bowls (`burrito-bowls`), Chicken and cheese quesadillas (`chicken-quesadillas`), Black bean and corn quesadillas (`quesadillas`), Black bean and corn rice bowls (`bean-rice-bowls`) |
| 2 · Beef | Beef tacos (`beef-tacos`), Spaghetti with meat sauce (`spaghetti-meat-sauce`), Cheesy beef and potato skillet (`beef-potato-skillet`), Beef and broccoli rice bowls (`beef-broccoli`), Loaded baked potatoes with black beans (`loaded-potatoes`) |
| 3 · Turkey | Ground turkey tacos (`turkey-tacos`), Turkey and bean chili (`turkey-chili`), Turkey marinara penne (`turkey-penne`), Turkey spaghetti with tomatoes (`turkey-spaghetti`), Egg and black bean breakfast tacos (`egg-bean-tacos`) |
| 4 · Chicken and rice | Cajun chicken and rice skillet (`cajun-chicken-rice`), Chicken and broccoli stir-fry (`chicken-broccoli`), Chicken fried rice (`chicken-fried-rice`), Egg fried rice (`fried-rice`), Sheet-pan chicken, potatoes and peppers (`chicken-potatoes`) |
| 5 · Sausage and potatoes | Red beans and rice with smoked sausage (`sausage-rice`), Smoked sausage, peppers and potatoes (`sausage-potatoes`), Smoked sausage and tomato penne (`sausage-penne`), Potato, pepper and egg hash (`potato-egg-hash`), Chicken marinara penne (`chicken-penne`) |

## Taking the photo (about one minute per dinner)

1. **Light:** daytime, next to a window, lights off, no flash. Turn the plate so the light comes from the side or back.
2. **Plate:** one serving on a plain plate or bowl, on a plain table or board. Nothing else in the frame: no logos, packaging or faces.
3. **Honest:** serve it exactly as the recipe makes it. Don't add garnish, sauce or sides the recipe doesn't have.
4. **Angle:** bowls and skillets from straight above; tacos, quesadillas and pasta from about 45°. Fill most of the frame with the food.
5. **Shape:** square, or leave space around the food. The app crops to a square in lists and a wide strip in Cook.
6. **Edits:** brightness and straightening only. No filters, and only a little extra color. Research shows richer color makes food look tastier, but a photo that's been pushed too far stops looking like the real dinner.
7. **Name it** with the dinner's id, then send the set to the Mac.

## Rights

Photos you take of your own cooking are yours. Using them in the app needs nothing else. Avoid people, especially children, and anything with a brand name.

## First 12 kitchen checks

Start with these recipes if the pilot has yet to suggest a stronger order. Swap in frequently chosen pilot meals when they teach us more. Check an ordinary two-person batch and repeat at four where pan size, timing or portions are uncertain. Use the app’s recipe as written and record any change made in the kitchen.

| Batch | Recipes and photo filenames |
| --- | --- |
| Shared Tex-Mex groceries | Sheet-pan chicken fajitas (`fajitas`), chicken and black bean burrito bowls (`burrito-bowls`), black bean and corn quesadillas (`quesadillas`) |
| Stovetop timing | Egg fried rice (`fried-rice`), turkey marinara penne (`turkey-penne`), turkey and bean chili (`turkey-chili`) |
| Larger batches | Beef and broccoli rice bowls (`beef-broccoli`), creamy chicken and rice bake (`creamy-chicken-rice`), tuna macaroni casserole (`tuna-casserole`) |
| More variety | Fish tacos (`fish-tacos`), loaded baked potatoes with black beans (`loaded-potatoes`), sweet potato and black bean tacos (`sweet-potato-tacos`) |

Record the number of people served, prep and total time, pan size, finished portions, any confusing step, package leftovers, and the filename. Use the filename including the original extension, such as `fish-tacos.heic`. Only switch to a built-in recipe photo after confirming it shows what that recipe produced. Finder and catalog cards already have licensed **Example photo** images for all 67 dinners while the kitchen work is underway.
