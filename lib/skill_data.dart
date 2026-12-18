// Built-in content for the skill tools (works offline).

class Lesson {
  final String id;
  final String title;
  final String level;
  final int minutes;
  final List<String> steps;

  const Lesson({
    required this.id,
    required this.title,
    required this.level,
    required this.minutes,
    required this.steps,
  });
}

class Ingredient {
  final String name;
  final double amount;
  final String unit;

  const Ingredient(this.name, this.amount, this.unit);
}

class Recipe {
  final String id;
  final String title;
  final int minutes;
  final String difficulty;
  final int servings;
  final List<Ingredient> ingredients;
  final List<String> steps;

  /// Timer (in minutes) for each step; 0 means no timer.
  final List<int> stepTimers;

  const Recipe({
    required this.id,
    required this.title,
    required this.minutes,
    required this.difficulty,
    required this.servings,
    required this.ingredients,
    required this.steps,
    required this.stepTimers,
  });
}

class Plant {
  final String name;
  final String sun;
  final String water;
  final String soil;
  final String sow;
  final String tip;
  final int waterEveryDays;

  const Plant({
    required this.name,
    required this.sun,
    required this.water,
    required this.soil,
    required this.sow,
    required this.tip,
    required this.waterEveryDays,
  });
}

class Experiment {
  final String id;
  final String title;
  final String aim;
  final List<String> apparatus;
  final List<String> steps;
  final List<String> columns;

  const Experiment({
    required this.id,
    required this.title,
    required this.aim,
    required this.apparatus,
    required this.steps,
    required this.columns,
  });
}

class QuizItem {
  final String question;
  final List<String> options;
  final int answer;

  const QuizItem(this.question, this.options, this.answer);
}

// ---------------------------------------------------------------------
// Lessons
// ---------------------------------------------------------------------
const Map<String, List<Lesson>> lessonsByCategory = {
  'Cooking': [
    Lesson(
      id: 'cook_safety',
      title: 'Kitchen Safety Basics',
      level: 'Beginner',
      minutes: 8,
      steps: [
        'Wash your hands with soap for 20 seconds.',
        'Tie back long hair and roll up loose sleeves.',
        'Keep pot handles turned inward, away from the edge.',
        'Use a dry cloth to hold hot pans, never a wet one.',
        'Keep a lid nearby to cover small oil fires. Never use water.',
        'Switch off the stove and gas knob after cooking.',
      ],
    ),
    Lesson(
      id: 'cook_knife',
      title: 'Knife Skills',
      level: 'Beginner',
      minutes: 12,
      steps: [
        'Place a damp cloth under the chopping board so it does not slip.',
        'Hold the knife handle firmly with your thumb and finger on the blade.',
        'Curl your other hand into a claw so fingertips stay safe.',
        'Cut flat side down: slice an onion in half first.',
        'Use a rocking motion, keeping the knife tip on the board.',
        'Wash and dry the knife right after use.',
      ],
    ),
    Lesson(
      id: 'cook_boil',
      title: 'Boiling and Simmering',
      level: 'Beginner',
      minutes: 10,
      steps: [
        'Fill the pot to about two thirds with water.',
        'Add a pinch of salt and bring to a rolling boil.',
        'Add food gently so hot water does not splash.',
        'Lower the flame to simmer: small bubbles only.',
        'Check doneness with a fork or by tasting.',
        'Drain carefully, pouring away from your face.',
      ],
    ),
    Lesson(
      id: 'cook_fry',
      title: 'Shallow Frying',
      level: 'Intermediate',
      minutes: 15,
      steps: [
        'Dry the food with a paper towel to avoid oil splashes.',
        'Heat the pan first, then add oil.',
        'Test the oil with a drop of batter: it should sizzle.',
        'Place food away from you so oil does not splash on you.',
        'Flip only once, when the edge turns golden.',
        'Rest on paper towel to remove extra oil.',
      ],
    ),
  ],
  'Gardening': [
    Lesson(
      id: 'gar_soil',
      title: 'Preparing the Soil',
      level: 'Beginner',
      minutes: 10,
      steps: [
        'Choose a spot with at least 5 to 6 hours of sunlight.',
        'Remove stones, weeds and old roots.',
        'Loosen the soil about 20 cm deep with a trowel.',
        'Mix in compost or old cow dung manure.',
        'Level the surface and water lightly.',
      ],
    ),
    Lesson(
      id: 'gar_seed',
      title: 'Sowing Seeds',
      level: 'Beginner',
      minutes: 10,
      steps: [
        'Soak hard seeds in water for a few hours.',
        'Make shallow holes: depth is about twice the seed size.',
        'Place 2 to 3 seeds in each hole and cover with soil.',
        'Press the soil gently and water with a light spray.',
        'Keep the soil damp, not flooded, until seedlings appear.',
        'Thin out weak seedlings after the first true leaves.',
      ],
    ),
    Lesson(
      id: 'gar_water',
      title: 'Watering and Sunlight',
      level: 'Beginner',
      minutes: 8,
      steps: [
        'Water early morning or evening, not at noon.',
        'Check the soil with your finger: water if the top 2 cm is dry.',
        'Water at the base, not on the leaves.',
        'Make sure the pot has drainage holes.',
        'Rotate pots weekly so all sides get light.',
      ],
    ),
    Lesson(
      id: 'gar_pest',
      title: 'Natural Pest Control',
      level: 'Intermediate',
      minutes: 12,
      steps: [
        'Check the underside of leaves for insects every week.',
        'Remove affected leaves and keep them away from the garden.',
        'Spray a mix of water and a little neem oil in the evening.',
        'Plant marigold and mint near vegetables to repel insects.',
        'Avoid over-watering: damp soil attracts fungus and pests.',
      ],
    ),
  ],
  'Laboratory': [
    Lesson(
      id: 'lab_safety',
      title: 'Lab Safety Rules',
      level: 'Beginner',
      minutes: 8,
      steps: [
        'Wear a lab coat, gloves and safety goggles.',
        'Tie back hair and wear closed shoes.',
        'Never eat, drink or taste anything in the lab.',
        'Read the label twice before using any chemical.',
        'Add acid to water, never water to acid.',
        'Know where the eyewash and fire extinguisher are.',
        'Wash your hands before leaving the lab.',
      ],
    ),
    Lesson(
      id: 'lab_pipette',
      title: 'Using a Pipette Correctly',
      level: 'Beginner',
      minutes: 10,
      steps: [
        'Rinse the pipette with a little of the solution.',
        'Use a pipette filler, never your mouth.',
        'Draw the liquid just above the mark.',
        'Release slowly until the bottom of the meniscus touches the mark.',
        'Touch the tip to the container wall and let it drain.',
      ],
    ),
    Lesson(
      id: 'lab_solution',
      title: 'Preparing a Solution',
      level: 'Intermediate',
      minutes: 15,
      steps: [
        'Calculate the mass of solute needed.',
        'Weigh it carefully on a balance using a weighing boat.',
        'Dissolve it in a little distilled water in a beaker.',
        'Transfer to a volumetric flask using a funnel.',
        'Rinse the beaker into the flask, then fill up to the mark.',
        'Cap and invert the flask several times to mix.',
      ],
    ),
    Lesson(
      id: 'lab_titration',
      title: 'Titration Basics',
      level: 'Advanced',
      minutes: 20,
      steps: [
        'Rinse the burette with the titrant and fill it above zero.',
        'Remove air bubbles from the tip and note the start reading.',
        'Pipette the sample into a conical flask and add indicator.',
        'Add titrant slowly while swirling the flask.',
        'Stop at the first permanent colour change.',
        'Note the final reading and repeat until two results agree.',
      ],
    ),
  ],
  'Art & Craft': [
    Lesson(
      id: 'art_shading',
      title: 'Pencil Shading',
      level: 'Beginner',
      minutes: 15,
      steps: [
        'Lightly sketch the outline using an HB pencil.',
        'Decide where the light is coming from.',
        'Shade the darkest parts first with a 4B pencil.',
        'Blend gradually towards the light area using a tissue or blending stump.',
        'Leave the brightest part as clean paper.',
        'Add a soft shadow under the object.',
      ],
    ),
    Lesson(
      id: 'art_colour',
      title: 'Colour Mixing',
      level: 'Beginner',
      minutes: 12,
      steps: [
        'Place the three primary colours on your palette: red, yellow, blue.',
        'Mix red and yellow to make orange.',
        'Mix blue and yellow to make green.',
        'Mix red and blue to make purple.',
        'Add white for light tints and a tiny bit of black for shades.',
        'Write down your mixes so you can repeat them.',
      ],
    ),
    Lesson(
      id: 'art_origami',
      title: 'Paper Boat (Origami)',
      level: 'Beginner',
      minutes: 10,
      steps: [
        'Take a rectangular sheet and fold it in half, then unfold.',
        'Fold the top corners to the centre line.',
        'Fold the bottom strip up on both sides.',
        'Open the middle and flatten into a diamond.',
        'Fold the bottom corners up to the top.',
        'Open again and pull the sides apart to form the boat.',
      ],
    ),
    Lesson(
      id: 'art_craft',
      title: 'Decorating a Photo Frame',
      level: 'Intermediate',
      minutes: 25,
      steps: [
        'Clean the frame and cut coloured paper to size.',
        'Glue the paper evenly and press out bubbles.',
        'Draw a simple pattern with a pencil first.',
        'Add details with markers, beads or paint.',
        'Let everything dry for at least 30 minutes.',
        'Add a thin coat of clear glue for shine.',
      ],
    ),
  ],
};

// ---------------------------------------------------------------------
// Safety checklists
// ---------------------------------------------------------------------
const Map<String, List<String>> checklistByCategory = {
  'Cooking': [
    'Hands washed with soap',
    'Hair tied back, sleeves rolled up',
    'Chopping board is stable and dry',
    'Pan handles turned inward',
    'Oven mitt or dry cloth nearby',
    'Gas knob checked, no smell of gas',
    'Lid ready for emergency oil fire',
  ],
  'Gardening': [
    'Gloves on',
    'Tools are clean and sharp',
    'Water source ready',
    'Soil is loosened and weeds removed',
    'Sun hat or cap on',
    'Fertilizer kept away from children and pets',
  ],
  'Laboratory': [
    'Lab coat on',
    'Safety goggles on',
    'Gloves on',
    'Hair tied back, closed shoes',
    'Chemical labels read twice',
    'Eyewash and extinguisher located',
    'Work area clean and dry',
  ],
  'Art & Craft': [
    'Work table covered with newspaper',
    'All materials and brushes ready',
    'Water cup filled',
    'Sharp tools kept away from children',
    'Room is well ventilated (paint, glue)',
    'Apron or old clothes on',
  ],
};

// ---------------------------------------------------------------------
// Timer presets (minutes)
// ---------------------------------------------------------------------
const Map<String, List<int>> timerPresets = {
  'Cooking': [1, 3, 5, 10, 15, 20, 30],
  'Gardening': [5, 10, 15, 30, 45, 60],
  'Laboratory': [1, 2, 5, 10, 15, 30],
  'Art & Craft': [5, 10, 15, 30, 45, 60],
};

// ---------------------------------------------------------------------
// Recipes
// ---------------------------------------------------------------------
const List<Recipe> recipes = [
  Recipe(
    id: 'masala_omelette',
    title: 'Masala Omelette',
    minutes: 10,
    difficulty: 'Easy',
    servings: 2,
    ingredients: [
      Ingredient('Eggs', 4, ''),
      Ingredient('Onion, chopped', 1, ''),
      Ingredient('Green chilli, chopped', 1, ''),
      Ingredient('Tomato, chopped', 1, ''),
      Ingredient('Salt', 0.5, 'tsp'),
      Ingredient('Oil', 2, 'tbsp'),
    ],
    steps: [
      'Chop the onion, tomato and green chilli finely.',
      'Beat the eggs with salt in a bowl.',
      'Mix the chopped vegetables into the eggs.',
      'Heat oil in a pan on medium flame.',
      'Pour the mixture and cook until the edges set.',
      'Flip carefully and cook the other side.',
    ],
    stepTimers: [0, 0, 0, 0, 2, 1],
  ),
  Recipe(
    id: 'doodh_patti',
    title: 'Doodh Patti Chai',
    minutes: 12,
    difficulty: 'Easy',
    servings: 2,
    ingredients: [
      Ingredient('Water', 1, 'cup'),
      Ingredient('Milk', 1, 'cup'),
      Ingredient('Tea leaves', 2, 'tsp'),
      Ingredient('Sugar', 2, 'tsp'),
      Ingredient('Cardamom (optional)', 1, ''),
    ],
    steps: [
      'Boil the water in a pot.',
      'Add tea leaves and cardamom, boil on low flame.',
      'Pour in the milk and sugar.',
      'Simmer and let it rise once or twice.',
      'Strain into cups and serve hot.',
    ],
    stepTimers: [3, 3, 0, 4, 0],
  ),
  Recipe(
    id: 'veg_pulao',
    title: 'Vegetable Pulao',
    minutes: 40,
    difficulty: 'Medium',
    servings: 4,
    ingredients: [
      Ingredient('Basmati rice', 2, 'cup'),
      Ingredient('Mixed vegetables', 1.5, 'cup'),
      Ingredient('Onion, sliced', 1, ''),
      Ingredient('Oil', 4, 'tbsp'),
      Ingredient('Whole spices (cumin, cloves, cardamom)', 1, 'tbsp'),
      Ingredient('Water', 3.5, 'cup'),
      Ingredient('Salt', 1, 'tsp'),
    ],
    steps: [
      'Wash the rice and soak it for 20 minutes.',
      'Heat oil and fry the sliced onion until golden.',
      'Add whole spices and vegetables and fry for 3 minutes.',
      'Add water and salt and bring to a boil.',
      'Add the drained rice and cook on high flame until water reduces.',
      'Cover and cook on low flame (dum) for 10 minutes.',
    ],
    stepTimers: [20, 6, 3, 0, 8, 10],
  ),
  Recipe(
    id: 'daal_tadka',
    title: 'Daal Tadka',
    minutes: 35,
    difficulty: 'Medium',
    servings: 4,
    ingredients: [
      Ingredient('Masoor or moong daal', 1, 'cup'),
      Ingredient('Water', 4, 'cup'),
      Ingredient('Turmeric', 0.5, 'tsp'),
      Ingredient('Salt', 1, 'tsp'),
      Ingredient('Oil or ghee', 3, 'tbsp'),
      Ingredient('Cumin seeds', 1, 'tsp'),
      Ingredient('Garlic cloves, sliced', 4, ''),
      Ingredient('Dried red chilli', 2, ''),
    ],
    steps: [
      'Wash the daal until the water runs clear.',
      'Boil daal with water, turmeric and salt until soft.',
      'Mash lightly with a spoon to make it creamy.',
      'Heat oil in a small pan for the tadka.',
      'Add cumin, garlic and red chilli and fry until fragrant.',
      'Pour the hot tadka over the daal and cover for a minute.',
    ],
    stepTimers: [0, 20, 0, 1, 2, 1],
  ),
  Recipe(
    id: 'aloo_sandwich',
    title: 'Aloo Sandwich',
    minutes: 20,
    difficulty: 'Easy',
    servings: 2,
    ingredients: [
      Ingredient('Potatoes, boiled', 2, ''),
      Ingredient('Bread slices', 4, ''),
      Ingredient('Butter', 2, 'tbsp'),
      Ingredient('Chaat masala', 1, 'tsp'),
      Ingredient('Salt', 0.5, 'tsp'),
      Ingredient('Green chutney', 2, 'tbsp'),
    ],
    steps: [
      'Peel and mash the boiled potatoes.',
      'Mix in salt and chaat masala.',
      'Spread butter and green chutney on the bread.',
      'Fill with the potato mixture and close the sandwich.',
      'Toast on a pan until golden on both sides.',
    ],
    stepTimers: [0, 0, 0, 0, 4],
  ),
];

// ---------------------------------------------------------------------
// Plants
// ---------------------------------------------------------------------
const List<Plant> plants = [
  Plant(
    name: 'Tomato',
    sun: 'Full sun (6 to 8 hours)',
    water: 'Deep watering every 2 days',
    soil: 'Rich, well-drained soil',
    sow: 'Feb to Mar, Aug to Sep',
    tip: 'Support the stem with a stick and remove side shoots.',
    waterEveryDays: 2,
  ),
  Plant(
    name: 'Green Chilli',
    sun: 'Full sun',
    water: 'Every 2 to 3 days',
    soil: 'Loamy soil with compost',
    sow: 'Feb to Apr',
    tip: 'Pinch the top when young to get a bushier plant.',
    waterEveryDays: 3,
  ),
  Plant(
    name: 'Mint (Pudina)',
    sun: 'Partial shade',
    water: 'Keep soil damp, every 1 to 2 days',
    soil: 'Moist, rich soil',
    sow: 'Almost all year',
    tip: 'Grow in its own pot because it spreads quickly.',
    waterEveryDays: 2,
  ),
  Plant(
    name: 'Coriander (Dhania)',
    sun: 'Morning sun, afternoon shade',
    water: 'Every 2 days',
    soil: 'Loose, well-drained soil',
    sow: 'Sep to Nov, Feb to Mar',
    tip: 'Sow seeds every 2 weeks for a steady supply.',
    waterEveryDays: 2,
  ),
  Plant(
    name: 'Spinach (Palak)',
    sun: 'Sun to partial shade',
    water: 'Every 2 days',
    soil: 'Nitrogen-rich soil',
    sow: 'Sep to Feb',
    tip: 'Cut outer leaves first so the plant keeps growing.',
    waterEveryDays: 2,
  ),
  Plant(
    name: 'Aloe Vera',
    sun: 'Bright light',
    water: 'Once a week, let soil dry fully',
    soil: 'Sandy, fast-draining soil',
    sow: 'Spring',
    tip: 'Over-watering is the most common reason it dies.',
    waterEveryDays: 7,
  ),
  Plant(
    name: 'Rose',
    sun: 'Full sun (5 to 6 hours)',
    water: 'Every 2 to 3 days',
    soil: 'Rich soil with manure',
    sow: 'Oct to Feb',
    tip: 'Prune dead stems after flowering.',
    waterEveryDays: 3,
  ),
  Plant(
    name: 'Money Plant',
    sun: 'Indirect light',
    water: 'Once or twice a week',
    soil: 'Any potting mix',
    sow: 'All year',
    tip: 'Can also grow in a bottle of water. Change water weekly.',
    waterEveryDays: 5,
  ),
  Plant(
    name: 'Tulsi (Basil)',
    sun: 'Full sun',
    water: 'Every 2 days',
    soil: 'Well-drained soil',
    sow: 'Mar to Jun',
    tip: 'Pinch off flower buds to keep leaves tender.',
    waterEveryDays: 2,
  ),
  Plant(
    name: 'Marigold (Genda)',
    sun: 'Full sun',
    water: 'Every 2 to 3 days',
    soil: 'Any garden soil',
    sow: 'Feb to Mar, Aug to Sep',
    tip: 'Plant near vegetables, it helps keep pests away.',
    waterEveryDays: 3,
  ),
];

// Pakistan season calendar: month number -> what to sow / do.
const Map<int, List<String>> seasonCalendar = {
  1: ['Sow: peas, spinach, coriander, carrot', 'Protect plants from frost at night', 'Prune roses'],
  2: ['Sow: tomato, chilli, brinjal (nursery)', 'Sow: marigold, sunflower', 'Add compost to beds'],
  3: ['Transplant tomato and chilli', 'Sow: okra, bottle gourd, cucumber', 'Start regular watering'],
  4: ['Sow: okra, tinda, bitter gourd', 'Mulch soil to keep it cool', 'Water early morning'],
  5: ['Sow: sponge gourd, cowpea', 'Give shade to young plants', 'Water daily in the heat'],
  6: ['Sow: basil, mint in shade', 'Protect plants from loo (hot wind)', 'Water evenings'],
  7: ['Sow: okra, bottle gourd (monsoon)', 'Watch for fungus after rain', 'Improve drainage'],
  8: ['Prepare beds for winter vegetables', 'Sow tomato (nursery)', 'Sow marigold'],
  9: ['Sow: coriander, spinach, radish', 'Sow: carrot, turnip', 'Transplant tomato'],
  10: ['Sow: peas, cauliflower, cabbage', 'Plant roses', 'Sow: lettuce, methi'],
  11: ['Sow: spinach, coriander, methi', 'Plant onion and garlic', 'Cover tender plants at night'],
  12: ['Sow: peas, spinach', 'Water less, plants grow slowly', 'Make compost from fallen leaves'],
};

const List<String> compostTips = [
  'Mix "green" waste (vegetable peels, tea leaves, grass) with "brown" waste (dry leaves, paper, straw) in about equal parts.',
  'Keep the pile damp like a squeezed sponge, not dripping wet.',
  'Turn the pile with a stick every 1 to 2 weeks to give it air.',
  'Do not add meat, bones, oil or dairy: they smell and attract pests.',
  'Chop big pieces into small ones so they break down faster.',
  'Compost is ready in 6 to 10 weeks when it looks dark and smells like earth.',
  'Use ready compost on top of the soil or mix it into pots every season.',
  'Banana peels and eggshells are great additions: crush the shells first.',
];

// ---------------------------------------------------------------------
// Laboratory
// ---------------------------------------------------------------------
const List<Experiment> experiments = [
  Experiment(
    id: 'exp_titration',
    title: 'Acid-Base Titration',
    aim: 'To find the concentration of an NaOH solution using standard HCl.',
    apparatus: [
      'Burette and stand',
      '25 mL pipette',
      'Conical flask',
      'Phenolphthalein indicator',
      'Standard HCl and NaOH solutions',
    ],
    steps: [
      'Rinse and fill the burette with HCl. Note the initial reading.',
      'Pipette 25 mL NaOH into the conical flask.',
      'Add 2 drops of phenolphthalein indicator.',
      'Add HCl slowly while swirling until the pink colour just disappears.',
      'Note the final burette reading.',
      'Repeat until two readings agree within 0.1 mL.',
    ],
    columns: ['Trial', 'Initial (mL)', 'Final (mL)', 'Volume (mL)'],
  ),
  Experiment(
    id: 'exp_density',
    title: 'Density of an Irregular Solid',
    aim: 'To find the density of a small stone using water displacement.',
    apparatus: [
      'Measuring cylinder',
      'Small stone',
      'Thread',
      'Electronic balance',
      'Water',
    ],
    steps: [
      'Measure the mass of the stone on the balance.',
      'Fill the cylinder with water and note the volume V1.',
      'Tie the stone with thread and lower it slowly into the water.',
      'Note the new volume V2.',
      'Volume of stone = V2 - V1. Density = mass / volume.',
    ],
    columns: ['Trial', 'Mass (g)', 'V1 (mL)', 'V2 (mL)'],
  ),
  Experiment(
    id: 'exp_ph',
    title: 'pH of Household Substances',
    aim: 'To compare the pH of common household liquids using pH paper.',
    apparatus: [
      'pH paper',
      'Test tubes or small cups',
      'Lemon juice, vinegar, water, soap solution, baking soda solution',
      'Dropper',
    ],
    steps: [
      'Pour a little of each liquid into a separate cup.',
      'Dip a strip of pH paper or use a dropper to wet it.',
      'Compare the colour with the pH chart.',
      'Record the pH and mark acid, neutral or base.',
    ],
    columns: ['Substance', 'Colour', 'pH', 'Acid / Base'],
  ),
  Experiment(
    id: 'exp_starch',
    title: 'Test for Starch',
    aim: 'To test different foods for the presence of starch using iodine.',
    apparatus: [
      'Iodine solution',
      'Dropper',
      'Potato, bread, apple, rice',
      'Plate or watch glass',
    ],
    steps: [
      'Place a small piece of each food on a plate.',
      'Add 2 drops of iodine solution on each.',
      'Observe the colour after one minute.',
      'Blue-black colour means starch is present.',
    ],
    columns: ['Food', 'Colour after iodine', 'Starch?', 'Note'],
  ),
];

const List<QuizItem> labSymbolQuiz = [
  QuizItem('A flame symbol on a bottle means the chemical is:',
      ['Flammable', 'Edible', 'Cold'], 0),
  QuizItem('A skull and crossbones symbol means:',
      ['Toxic (poisonous)', 'Recyclable', 'Fragile'], 0),
  QuizItem('A symbol showing a hand and a test tube with liquid dripping means:',
      ['Corrosive', 'Magnetic', 'Sweet'], 0),
  QuizItem('An exclamation mark in a diamond usually means:',
      ['Irritant or harmful', 'Safe', 'Expired'], 0),
  QuizItem('A circle with a flame above it means the chemical is:',
      ['An oxidiser', 'Frozen', 'A food'], 0),
  QuizItem('A symbol showing a dead tree and fish means:',
      ['Harmful to the environment', 'Good for plants', 'Waterproof'], 0),
  QuizItem('A gas cylinder symbol means:',
      ['Gas under pressure', 'Water supply', 'Empty container'], 0),
  QuizItem('Which item should you ALWAYS wear in a chemistry lab?',
      ['Safety goggles', 'Sunglasses', 'Headphones'], 0),
];

const List<QuizItem> labVivaQuiz = [
  QuizItem('Which instrument measures the volume of liquid very precisely during titration?',
      ['Burette', 'Beaker', 'Test tube'], 0),
  QuizItem('What is the pH of pure water at room temperature?',
      ['7', '1', '14'], 0),
  QuizItem('In a titration, the point where the indicator changes colour is called the:',
      ['End point', 'Boiling point', 'Melting point'], 0),
  QuizItem('Always add ___ to water when diluting.',
      ['Acid', 'Sand', 'Oil'], 0),
  QuizItem('What is the unit of molarity?',
      ['mol/L', 'g/mL', 'm/s'], 0),
  QuizItem('Which is the best way to read the volume in a measuring cylinder?',
      ['At eye level, at the bottom of the meniscus', 'From above', 'From below the table'], 0),
  QuizItem('Density is equal to:',
      ['Mass divided by volume', 'Volume divided by mass', 'Mass times volume'], 0),
  QuizItem('What should you do first if a chemical spills on your skin?',
      ['Rinse with plenty of water and tell the teacher', 'Wipe with tissue', 'Ignore it'], 0),
];

// ---------------------------------------------------------------------
// Art & Craft
// ---------------------------------------------------------------------
const Map<String, int> artColours = {
  'Red': 0xFFE53935,
  'Yellow': 0xFFFDD835,
  'Blue': 0xFF1E88E5,
  'White': 0xFFFFFFFF,
  'Black': 0xFF212121,
  'Green': 0xFF43A047,
  'Orange': 0xFFFB8C00,
  'Purple': 0xFF8E24AA,
};

/// Key is the two colour names sorted alphabetically and joined with "+".
const Map<String, List<dynamic>> colourMixes = {
  'Red+Yellow': ['Orange', 0xFFFB8C00],
  'Blue+Yellow': ['Green', 0xFF43A047],
  'Blue+Red': ['Purple', 0xFF8E24AA],
  'Red+White': ['Pink', 0xFFF48FB1],
  'Blue+White': ['Light blue', 0xFF90CAF9],
  'White+Yellow': ['Cream', 0xFFFFF59D],
  'Black+White': ['Grey', 0xFF9E9E9E],
  'Black+Red': ['Dark red (maroon)', 0xFF7F0000],
  'Black+Blue': ['Navy blue', 0xFF0D2A5C],
  'Black+Yellow': ['Olive green', 0xFF827717],
  'Green+Red': ['Brown', 0xFF6D4C41],
  'Orange+Blue': ['Brown', 0xFF6D4C41],
  'Purple+Yellow': ['Brown', 0xFF6D4C41],
  'White+Green': ['Mint', 0xFFA5D6A7],
  'Orange+White': ['Peach', 0xFFFFCCBC],
  'Purple+White': ['Lavender', 0xFFD1C4E9],
  'Orange+Red': ['Red-orange', 0xFFE64A19],
  'Orange+Yellow': ['Golden yellow', 0xFFFFB300],
  'Blue+Green': ['Teal', 0xFF00897B],
  'Green+Yellow': ['Lime green', 0xFFC0CA33],
  'Blue+Purple': ['Indigo', 0xFF3949AB],
  'Purple+Red': ['Magenta', 0xFFC2185B],
};

class Palette {
  final String name;
  final List<int> colours;
  const Palette(this.name, this.colours);
}

const List<Palette> palettes = [
  Palette('Sunset', [0xFFFF6B6B, 0xFFFFA06B, 0xFFFFD36B, 0xFFC44569, 0xFF574B90]),
  Palette('Ocean', [0xFF03396C, 0xFF005B96, 0xFF6497B1, 0xFFB3CDE0, 0xFFE8F4FA]),
  Palette('Forest', [0xFF1B4332, 0xFF2D6A4F, 0xFF52B788, 0xFF95D5B2, 0xFFD8F3DC]),
  Palette('Pastel', [0xFFFFC8DD, 0xFFFFAFCC, 0xFFBDE0FE, 0xFFA2D2FF, 0xFFCDB4DB]),
  Palette('Earth', [0xFF582F0E, 0xFF7F4F24, 0xFFB08968, 0xFFDDB892, 0xFFEDE0D4]),
  Palette('Lavender', [0xFF3B3558, 0xFF7F70B8, 0xFFA296D0, 0xFFCFCAE3, 0xFFECEBF3]),
];

const List<String> dailyChallenges = [
  'Draw your favourite fruit using only 3 colours.',
  'Make a paper boat and decorate it.',
  'Sketch a tree using only dots.',
  'Paint a sunset with warm colours.',
  'Draw your hand and turn it into an animal.',
  'Make a bookmark from coloured paper.',
  'Draw a house using only circles and triangles.',
  'Paint the sky in 3 different moods.',
  'Create a pattern using your fingerprints.',
  'Draw your room from a bird view.',
  'Make a greeting card for a friend.',
  'Paint a flower with only two colours and white.',
  'Draw a cat in one continuous line.',
  'Make a small collage using old magazines.',
  'Sketch a cup and shade it with one light source.',
  'Draw a mountain scene with a river.',
  'Create a mandala with a pencil and ruler.',
  'Decorate an old jar with paint.',
  'Paint a rainy day using blue and grey.',
  'Draw a bird sitting on a branch.',
  'Fold 3 different origami shapes.',
  'Draw your favourite food as a cartoon.',
  'Make a rangoli-style pattern with colours.',
  'Draw the moon in 4 different phases.',
  'Paint a portrait of a family member.',
  'Draw a city skyline at night.',
  'Make a pen holder from a used bottle.',
  'Draw a butterfly with symmetrical wings.',
  'Paint a cup of tea using watercolours.',
  'Draw an object from memory, then compare with the real one.',
];
