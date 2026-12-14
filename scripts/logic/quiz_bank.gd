class_name QuizBank
extends RefCounted
## The multiple-choice questions, one list per quiz subject (in Strings.QUIZ_SUBJECTS order).
## Each question: [the question, the right answer, then three wrong ones]. The options are
## shuffled onto A-D when a quiz version is made, so the right one can be any letter.
## All in-game text: keep it short (it is printed on the test, options on one line).

const GEOGRAPHY: Array = [
	["Which is the largest ocean?", "Pacific", "Atlantic", "Indian", "Arctic"],
	["Which is the longest river?", "Nile", "Thames", "Danube", "Rhine"],
	["Which continent is Kenya in?", "Africa", "Asia", "Europe", "South America"],
	["Which is the biggest desert?", "Sahara", "Gobi", "Kalahari", "Atacama"],
	["Which is the highest mountain?", "Everest", "Kilimanjaro", "Mont Blanc", "Etna"],
	["Which country is shaped like a boot?", "Italy", "Spain", "Chile", "Norway"],
	["Which is the biggest country?", "Russia", "China", "Brazil", "India"],
	["Which continent is the coldest?", "Antarctica", "Europe", "Asia", "Australia"],
	["Where is the Eiffel Tower?", "Paris", "Rome", "Berlin", "Madrid"],
	["Which sea has no outlet and is very salty?", "Dead Sea", "Red Sea", "North Sea", "Black Sea"],
	["Which country has the most people?", "India", "Canada", "Japan", "Mexico"],
	["Which line splits Earth into north and south?", "Equator", "Prime meridian", "Tropic of Cancer", "Date line"],
	["Which ocean is between Europe and America?", "Atlantic", "Pacific", "Indian", "Southern"],
	["Where are the pyramids of Giza?", "Egypt", "Peru", "Mexico", "Greece"],
	["Which country is an island continent?", "Australia", "Iceland", "Japan", "Madagascar"],
	["Which mountains are in Nepal?", "Himalayas", "Alps", "Andes", "Rockies"],
	["Which river flows through Vienna?", "Danube", "Seine", "Thames", "Volga"],
	["Which country has the most lakes?", "Canada", "Egypt", "Spain", "Chile"],
	["What is a piece of land surrounded by water?", "Island", "Valley", "Plateau", "Canyon"],
	["Which rainforest is the biggest?", "Amazon", "Congo", "Daintree", "Borneo"],
	["Which country is famous for fjords?", "Norway", "Poland", "Hungary", "Portugal"],
	["Which city is on two continents?", "Istanbul", "Cairo", "Athens", "Moscow"],
	["What do we call a mountain that erupts?", "Volcano", "Glacier", "Dune", "Delta"],
	["Which is the smallest continent?", "Australia", "Europe", "Antarctica", "Africa"],
	["Where is the Great Barrier Reef?", "Australia", "Brazil", "Japan", "Greece"],
	["Which country has the city of Kyoto?", "Japan", "China", "Korea", "Thailand"],
	["Which way does a compass needle point?", "North", "South", "East", "West"],
	["Which is the largest island?", "Greenland", "Iceland", "Cuba", "Sicily"],
	["Which river flows through London?", "Thames", "Seine", "Rhine", "Elbe"],
	["Which country has the Andes and Lima?", "Peru", "Kenya", "Sweden", "Egypt"],
]
const HISTORY: Array = [
	["Who was the first man on the Moon?", "Neil Armstrong", "Yuri Gagarin", "Buzz Lightyear", "Elvis"],
	["Who painted the Mona Lisa?", "Leonardo", "Picasso", "Van Gogh", "Monet"],
	["Which empire built the Colosseum?", "Roman", "Greek", "Ottoman", "Aztec"],
	["Who wrote Romeo and Juliet?", "Shakespeare", "Dickens", "Tolkien", "Homer"],
	["Which ship sank in 1912?", "Titanic", "Mayflower", "Victory", "Santa Maria"],
	["Where did the Olympic Games begin?", "Greece", "Italy", "China", "Egypt"],
	["Who was the first US president?", "Washington", "Lincoln", "Jefferson", "Kennedy"],
	["Which war ended in 1945?", "World War II", "World War I", "Cold War", "Hundred Years' War"],
	["Who discovered penicillin?", "Fleming", "Newton", "Darwin", "Edison"],
	["Who were the kings of ancient Egypt?", "Pharaohs", "Emperors", "Sultans", "Tsars"],
	["What fell in Berlin in 1989?", "The Wall", "A bridge", "The tower", "The palace"],
	["Who sailed to America in 1492?", "Columbus", "Magellan", "Cook", "Drake"],
	["Who invented the light bulb (most famously)?", "Edison", "Bell", "Tesla", "Ford"],
	["Which people sailed in longships?", "Vikings", "Romans", "Aztecs", "Mongols"],
	["Who was Napoleon?", "French emperor", "Spanish king", "Roman god", "Pirate"],
	["Who freed slaves in the US in 1863?", "Lincoln", "Washington", "Nixon", "Grant"],
	["Who first flew a powered plane?", "Wright brothers", "Lumiere brothers", "Marx brothers", "Grimm brothers"],
	["What did Gutenberg invent?", "Printing press", "Telephone", "Steam engine", "Compass"],
	["Who led India's peaceful protests?", "Gandhi", "Mandela", "Churchill", "Lenin"],
	["Which city was buried by Vesuvius?", "Pompeii", "Venice", "Athens", "Troy"],
	["Who was the first person in space?", "Yuri Gagarin", "Neil Armstrong", "John Glenn", "Laika"],
	["Which queen ruled Britain for 70 years?", "Elizabeth II", "Victoria", "Anne", "Mary"],
	["Which wall was built in ancient China?", "Great Wall", "Hadrian's Wall", "Berlin Wall", "Wailing Wall"],
	["Who wrote about evolution?", "Darwin", "Newton", "Galileo", "Freud"],
	["In which country was the Renaissance born?", "Italy", "Russia", "Norway", "Japan"],
	["Who was Cleopatra?", "Queen of Egypt", "Roman goddess", "Greek poet", "Viking chief"],
	["Which tool came first?", "Stone axe", "Iron sword", "Steam engine", "Plough"],
	["Who built Machu Picchu?", "Incas", "Romans", "Vikings", "Celts"],
	["Who was Mozart?", "A composer", "A painter", "A king", "An explorer"],
	["Which country gave the USA the Statue of Liberty?", "France", "Britain", "Spain", "Germany"],
]
const BIOLOGY: Array = [
	["Which organ pumps blood?", "Heart", "Lungs", "Liver", "Brain"],
	["What do plants make food from?", "Sunlight", "Moonlight", "Soil only", "Rocks"],
	["How many legs does an insect have?", "Six", "Eight", "Four", "Ten"],
	["Which animal is a mammal?", "Dolphin", "Shark", "Trout", "Octopus"],
	["What do lungs take in?", "Oxygen", "Salt", "Sugar", "Iron"],
	["What is the biggest animal ever?", "Blue whale", "Elephant", "T. rex", "Giraffe"],
	["What do bees make?", "Honey", "Milk", "Silk", "Wax paper"],
	["Which part of a plant takes in water?", "Roots", "Petals", "Seeds", "Fruit"],
	["How many bones does an adult have?", "206", "106", "306", "56"],
	["What does a caterpillar become?", "Butterfly", "Spider", "Beetle", "Bee"],
	["Which blood cells fight germs?", "White", "Red", "Blue", "Green"],
	["Which animal is cold-blooded?", "Snake", "Cat", "Horse", "Owl"],
	["What gas do plants give off?", "Oxygen", "Helium", "Smoke", "Steam"],
	["Where is the smallest bone?", "Ear", "Foot", "Hand", "Nose"],
	["What do herbivores eat?", "Plants", "Meat", "Fish", "Insects"],
	["What is a baby frog called?", "Tadpole", "Kid", "Cub", "Calf"],
	["Which organ cleans the blood?", "Kidney", "Heart", "Stomach", "Lung"],
	["How many chambers does a human heart have?", "Four", "Two", "Three", "Six"],
	["Which sense uses the tongue?", "Taste", "Hearing", "Sight", "Smell"],
	["What carries genes?", "DNA", "Sweat", "Saliva", "Hair gel"],
	["Which animal has a pouch?", "Kangaroo", "Lion", "Wolf", "Zebra"],
	["What is the green stuff in leaves?", "Chlorophyll", "Chalk", "Keratin", "Iron"],
	["Which is the largest organ?", "Skin", "Liver", "Heart", "Brain"],
	["What do gills let fish do?", "Breathe", "See", "Hear", "Swim faster"],
	["Which bird cannot fly?", "Ostrich", "Eagle", "Sparrow", "Parrot"],
	["What is a group of wolves called?", "Pack", "Herd", "School", "Flock"],
	["What do spiders spin?", "Webs", "Nests", "Cocoons", "Hives"],
	["Which vitamin does sunlight help make?", "D", "A", "C", "K"],
	["Which animal changes colour to hide?", "Chameleon", "Hippo", "Goose", "Moose"],
	["What do we call animals active at night?", "Nocturnal", "Herbivores", "Migratory", "Aquatic"],
]


## The questions for multiple-choice subject `subject` (empty if it has none).
static func questions(subject: int) -> Array:
	match subject:
		0:
			return GEOGRAPHY
		1:
			return HISTORY
		2:
			return BIOLOGY
	return []
