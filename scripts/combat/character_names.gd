# Build 179: Massive Empire-Flavored Character Name Pools (Pure RefCounted).
# Provides rich, culturally distinct given names, surnames, noble Manticoran hyphenates,
# and gritty frontier pirate callsigns across all Honorverse powers & Minor Polities.
class_name CharacterNames
extends RefCounted

const FACTION_KEYS := ["manticore", "haven", "andermani", "silesia", "pirates", "solarian", "neutral"]

# Build 228: Gender-tagged first-name pools so generated names always match officer portraits.
const FIRST_NAMES_MALE_BY_FACTION := {
	"manticore": [
		"Alistair", "Andrew", "Angus", "Arthur", "Benedict", "Callum", "Cecil", "Cedric", "Ciaran", "Colin",
		"Conor", "Declan", "Dermott", "Donald", "Douglas", "Duncan", "Edmund", "Edward", "Emrys", "Ewan",
		"Fergus", "Francis", "Frederick", "Gareth", "Gavin", "Geoffrey", "Gilbert", "Gordon", "Graham", "Gregor",
		"Hamish", "Henry", "Hugh", "Iain", "Jameson", "Julian", "Keith", "Kenneth", "Lachlan", "Laurence",
		"Lawrence", "Liam", "Llewellyn", "Malcolm", "Merrick", "Murdock", "Neil", "Neville", "Nigel", "Oliver",
		"Oswald", "Owen", "Quentin", "Reginald", "Richard", "Roderick", "Ronan", "Rowan", "Rupert", "Seamus",
		"Stuart", "Thomas", "Trevor", "Wallace",
	],
	"haven": [
		"Adrien", "Alain", "Alexandre", "Amos", "Andre", "Antoine", "Armand", "Arnaud", "Baptiste", "Bastien",
		"Benoit", "Bernard", "Charles", "Christophe", "Claude", "Clement", "Damien", "Daniel", "Didier", "Edmond",
		"Emile", "Etienne", "Eugene", "Fabien", "Florent", "Francois", "Gabriel", "Gaston", "Gerald", "Guillaume",
		"Gustave", "Henri", "Herve", "Jacques", "Jean", "Jean-Luc", "Jerome", "Jose", "Jules", "Laurent",
		"Leon", "Lionel", "Luc", "Lucien", "Marcel", "Mateo", "Mathieu", "Maurice", "Maxime", "Michel",
		"Nicolas", "Olivier", "Pascal", "Philippe", "Pierre", "Rafael", "Raimond", "Remi", "Rene", "Sebastien",
	],
	"andermani": [
		"Adalbert", "Albrecht", "Armin", "August", "Bao", "Bernd", "Bo", "Carsten", "Chen", "Cheng",
		"Christoph", "Detlef", "Dieter", "Dietrich", "Eberhard", "Eckhard", "Erich", "Ernst", "Erwin", "Falk",
		"Florian", "Friedrich", "Gang", "Gerd", "Gerhard", "Gottfried", "Gregor", "Gunther", "Gustav", "Hans",
		"Harald", "Heinrich", "Heinz", "Helmut", "Henrik", "Hermann", "Holger", "Horst", "Jian", "Jian-Guo",
		"Jin", "Joachim", "Johann", "Jorg", "Jun", "Jurgen", "Kai", "Karl", "Karsten", "Klaus",
		"Konrad", "Kurt", "Lei", "Lothar", "Ludwig", "Lukas", "Manfred", "Matthias", "Ming", "Norbert",
		"Otto", "Qiang", "Rainer", "Reinhard", "Rolf", "Rudolf", "Siegfried", "Stefan", "Ulrich", "Volker",
		"Walther", "Wei", "Wolfgang",
	],
	"silesia": [
		"Adam", "Aleksander", "Andrzej", "Antoni", "Arkadiusz", "Artur", "Balazs", "Bartosz", "Bence", "Bogdan",
		"Bohdan", "Boleslaw", "Bronislaw", "Cezary", "Csaba", "Dalibor", "Damian", "Dariusz", "Darius", "Emil",
		"Filip", "Frantisek", "Gabor", "Grzegorz", "Henryk", "Ireneusz", "Istvan", "Jacek", "Jakub", "Jan",
		"Janusz", "Jaromir", "Jaroslaw", "Jerzy", "Jindrich", "Jiri", "Josef", "Kacper", "Kamil", "Karel",
		"Kazimierz", "Krzysztof", "Laszlo", "Lech", "Leszek", "Lubomir", "Lukasz", "Maciej", "Marcin", "Marek",
		"Marian", "Mariusz", "Mateusz", "Michal", "Miklos", "Milan", "Milosz", "Ondrej", "Oskar", "Patryk",
		"Pawel", "Piotr", "Radek", "Radoslaw", "Roman", "Szymon", "Tomasz", "Vaclav", "Wojciech", "Zoltan",
	],
	"pirates": [
		"Ace", "Ark", "Bane", "Beck", "Bram", "Briggs", "Brock", "Cade", "Cage", "Cairn",
		"Cal", "Chase", "Cobb", "Cole", "Corvo", "Cross", "Crow", "Dax", "Deck", "Deke",
		"Dorn", "Drago", "Drake", "Dusk", "Enzo", "Fenn", "Flint", "Gage", "Garth", "Grim",
		"Gunn", "Hal", "Harlan", "Hawk", "Holt", "Hound", "Jace", "Jack", "Jax", "Jett",
		"Kael", "Kane", "Karr", "Kip", "Knox", "Korr", "Locke", "Mace", "Mack", "Mire",
		"Moss", "Nero", "Orin", "Pace", "Pike", "Rafe", "Raze", "Reno", "Rift", "Rook",
		"Rourke", "Rust", "Shade", "Shard", "Stark", "Steele", "Stryker", "Talon", "Tark", "Thane",
		"Thorne", "Trace", "Vance", "Varro", "Vex", "Voss", "Wade", "Ward", "Wulf", "Zane",
		"Zeke",
	],
	"solarian": [
		"Aarav", "Arjun", "Bilal", "Carlos", "Chidi", "Daiki", "Darius", "Deepak", "Diego", "Elias",
		"Emeka", "Gabriel", "Gaurav", "Hassan", "Henrik", "Hiroshi", "Hugo", "Ibrahim", "Isaac", "Ishaan",
		"Ivan", "Javier", "Ji-Hoon", "Jin", "Jonas", "Kaito", "Karim", "Kenji", "Kofi", "Kwame",
		"Leonardo", "Liam", "Lucas", "Malik", "Marco", "Mateo", "Matteo", "Min-Jun", "Mohamed", "Nikhil",
		"Nikolai", "Noah", "Omar", "Rafael", "Rajesh", "Ren", "Rohan", "Samir", "Santiago", "Satoshi",
		"Siddharth", "Soren", "Takashi", "Tariq", "Thabo", "Tomas", "Vikram", "Wei", "Yusuf",
	],
	"neutral": [
		"Aaron", "Aidan", "Amos", "Bryce", "Caleb", "Cyrus", "Daniel", "Eli", "Elias", "Elijah",
		"Emrys", "Ephraim", "Ethan", "Ezra", "Garrick", "Gideon", "Hollis", "Ian", "Isaac", "Isaiah",
		"Jacob", "Jared", "Jeremiah", "Jesse", "Joel", "Jonah", "Jonathan", "Jordan", "Joshua", "Josiah",
		"Julian", "Levi", "Lucas", "Luke", "Malachi", "Marek", "Matthew", "Micah", "Nathan", "Nathaniel",
		"Nehemiah", "Noah", "Orrin", "Owen", "Philip", "Quill", "Reuben", "Samuel", "Saul", "Seth",
		"Simon", "Solomon", "Soren", "Timothy", "Titus", "Tobias", "Ulric", "Wendell", "Yusuf", "Zachariah",
	],
}

const FIRST_NAMES_FEMALE_BY_FACTION := {
	"manticore": [
		"Alys", "Arabella", "Beatrice", "Bridget", "Bronwyn", "Caroline", "Catriona", "Charlotte", "Clara", "Cressida",
		"Deirdre", "Eileen", "Eleanor", "Elspeth", "Evelyn", "Fiona", "Flora", "Genevieve", "Georgina", "Gwendolyn",
		"Harriet", "Helena", "Imogen", "Iona", "Isobel", "Jocelyn", "Kirsten", "Kirsty", "Lavinia", "Lindsay",
		"Lydia", "Maeve", "Margaret", "Millicent", "Miriam", "Moira", "Morag", "Nora", "Orla", "Penelope",
		"Philippa", "Rhiannon", "Rosalind", "Siobhan", "Tamsin", "Waverly",
	],
	"haven": [
		"Agathe", "Aline", "Amelie", "Aurelie", "Beatriz", "Bernadette", "Blanche", "Brigitte", "Camille", "Carmen",
		"Cecile", "Celine", "Chantal", "Claire", "Colette", "Corinne", "Danielle", "Delphine", "Denise", "Dominique",
		"Emilie", "Estelle", "Florence", "Francoise", "Gabrielle", "Genevieve", "Giselle", "Helene", "Henriette", "Ines",
		"Irene", "Isabelle", "Jeanne", "Josephine", "Juliette", "Laure", "Louisa", "Lucie", "Madeleine", "Margot",
		"Marianne", "Monique", "Nadine", "Nathalie", "Nicole", "Odette", "Paulette", "Sabine", "Sofia", "Valerie",
	],
	"andermani": [
		"Anika", "Anneliese", "Astrid", "Bettina", "Birgit", "Brunhilde", "Clara", "Dorothea", "Fan", "Fei",
		"Fen", "Franziska", "Frieda", "Gisela", "Gudrun", "Hannelore", "Heike", "Helga", "Hua", "Hui",
		"Ilse", "Ingrid", "Jing", "Katrin", "Kerstin", "Kunigunde", "Lian", "Margarete", "Mei", "Mei-Ling",
		"Monika", "Nora", "Ping", "Sabine", "Sigrid", "Susanne", "Ute",
	],
	"silesia": [
		"Agnieszka", "Alena", "Aneta", "Anna", "Barbora", "Beata", "Dagmara", "Dorota", "Edyta", "Elzbieta",
		"Erika", "Eszter", "Ewa", "Halina", "Hana", "Hanna", "Helena", "Ildiko", "Ilona", "Iwona",
		"Janina", "Joanna", "Jolanta", "Justyna", "Kamila", "Karolina", "Katarzyna", "Kinga", "Klara", "Lenka",
		"Lidia", "Lucie", "Magdalena", "Malgorzata", "Marketa", "Marta", "Martina", "Monika", "Natalia", "Nikola",
		"Petra", "Rasa", "Zofia",
	],
	"pirates": [
		"Ash", "Cass", "Cinder", "Jade", "Joss", "Kestrel", "Kyra", "Lark", "Lynx", "Mara",
		"Maren", "Nora", "Nyx", "Orla", "Quinn", "Reese", "Remy", "Rhea", "Sable", "Sloan",
		"Sloane", "Talia", "Vega", "Vesper", "Wren", "Zara", "Zora",
	],
	"solarian": [
		"Amina", "Ananya", "Andrea", "Astrid", "Avery", "Ayaka", "Camila", "Chiara", "Claire", "Elena",
		"Farah", "Fatima", "Freja", "Hana", "Haruka", "Imani", "Ines", "Jasmine", "Julia", "Kavita",
		"Layla", "Leila", "Linh", "Lucia", "Mariana", "Maya", "Meera", "Mei", "Nadia", "Neha",
		"Ngozi", "Noor", "Olivia", "Paloma", "Paula", "Priya", "Rosa", "Rumi", "Sadia", "Salma",
		"Sara", "Selena", "Seo-Yeon", "Shreya", "Sofia", "Sora", "Tessa", "Valeria", "Yael", "Yuki",
		"Zainab",
	],
	"neutral": [
		"Abigail", "Alys", "Bethany", "Deborah", "Delia", "Eliza", "Esther", "Faith", "Fenna", "Grace",
		"Hannah", "Hope", "Ines", "Joanna", "Judith", "Kestrel", "Leah", "Linnea", "Lydia", "Martha",
		"Mary", "Miriam", "Morgan", "Naomi", "Nora", "Petra", "Priscilla", "Rachel", "Rebecca", "Rosalind",
		"Ruth", "Sarah", "Susannah", "Tamar", "Tamsin", "Vesna", "Xanthe", "Zora",
	],
}

static var _gender_lookup_cache: Dictionary = {}

const FIRST_NAMES_BY_FACTION := {
	"manticore": [
		"Alistair", "Alys", "Andrew", "Angus", "Arabella", "Arthur", "Beatrice", "Benedict", "Bridget", "Bronwyn",
		"Callum", "Caroline", "Catriona", "Cecil", "Cedric", "Charlotte", "Ciaran", "Clara", "Colin", "Conor",
		"Cressida", "Declan", "Deirdre", "Dermott", "Donald", "Douglas", "Duncan", "Edmund", "Edward", "Eileen",
		"Eleanor", "Elspeth", "Emrys", "Evelyn", "Ewan", "Fergus", "Fiona", "Flora", "Francis", "Frederick",
		"Gareth", "Gavin", "Genevieve", "Geoffrey", "Georgina", "Gilbert", "Gordon", "Graham", "Gregor", "Gwendolyn",
		"Hamish", "Harriet", "Helena", "Henry", "Hugh", "Iain", "Imogen", "Iona", "Isobel", "Jameson",
		"Jocelyn", "Julian", "Keith", "Kenneth", "Kirsten", "Kirsty", "Lachlan", "Laurence", "Lavinia", "Lawrence",
		"Liam", "Lindsay", "Llewellyn", "Lydia", "Maeve", "Malcolm", "Margaret", "Merrick", "Millicent", "Miriam",
		"Moira", "Morag", "Murdock", "Neil", "Neville", "Nigel", "Nora", "Oliver", "Orla", "Oswald",
		"Owen", "Penelope", "Philippa", "Quentin", "Reginald", "Rhiannon", "Richard", "Roderick", "Ronan", "Rosalind",
		"Rowan", "Rupert", "Seamus", "Siobhan", "Stuart", "Tamsin", "Thomas", "Trevor", "Wallace", "Waverly",
	],
	"haven": [
		"Adrien", "Agathe", "Alain", "Alexandre", "Aline", "Amelie", "Amos", "Andre", "Antoine", "Armand",
		"Arnaud", "Aurelie", "Baptiste", "Bastien", "Beatriz", "Benoit", "Bernadette", "Bernard", "Blanche", "Brigitte",
		"Camille", "Carmen", "Cecile", "Celine", "Chantal", "Charles", "Christophe", "Claire", "Claude", "Clement",
		"Colette", "Corinne", "Damien", "Daniel", "Danielle", "Delphine", "Denise", "Didier", "Dominique", "Edmond",
		"Emile", "Emilie", "Estelle", "Etienne", "Eugene", "Fabien", "Florence", "Florent", "Francois", "Francoise",
		"Gabriel", "Gabrielle", "Gaston", "Genevieve", "Gerald", "Giselle", "Guillaume", "Gustave", "Helene", "Henri",
		"Henriette", "Herve", "Ines", "Irene", "Isabelle", "Jacques", "Jean", "Jean-Luc", "Jeanne", "Jerome",
		"Jose", "Josephine", "Jules", "Juliette", "Laurent", "Laure", "Leon", "Lionel", "Louisa", "Luc",
		"Lucie", "Lucien", "Madeleine", "Marcel", "Margot", "Marianne", "Mateo", "Mathieu", "Maurice", "Maxime",
		"Michel", "Monique", "Nadine", "Nathalie", "Nicolas", "Nicole", "Odette", "Olivier", "Pascal", "Paulette",
		"Philippe", "Pierre", "Rafael", "Raimond", "Remi", "Rene", "Sebastien", "Sabine", "Sofia", "Valerie",
	],
	"andermani": [
		"Adalbert", "Albrecht", "Anika", "Anneliese", "Armin", "Astrid", "August", "Bao", "Bernd", "Bettina",
		"Birgit", "Bo", "Brunhilde", "Carsten", "Chen", "Cheng", "Christoph", "Clara", "Detlef", "Dieter",
		"Dietrich", "Dorothea", "Eberhard", "Eckhard", "Erich", "Ernst", "Erwin", "Falk", "Fan", "Fei",
		"Fen", "Florian", "Franziska", "Frieda", "Friedrich", "Gang", "Gerd", "Gerhard", "Gisela", "Gottfried",
		"Gregor", "Gudrun", "Gunther", "Gustav", "Hannelore", "Hans", "Harald", "Heike", "Heinrich", "Heinz",
		"Helga", "Helmut", "Henrik", "Hermann", "Holger", "Horst", "Hua", "Hui", "Ilse", "Ingrid",
		"Jian", "Jian-Guo", "Jin", "Jing", "Joachim", "Johann", "Jorg", "Jun", "Jurgen", "Kai",
		"Karl", "Karsten", "Katrin", "Kerstin", "Klaus", "Konrad", "Kunigunde", "Kurt", "Lei", "Lian",
		"Lothar", "Ludwig", "Lukas", "Manfred", "Margarete", "Matthias", "Mei", "Mei-Ling", "Ming", "Monika",
		"Nora", "Norbert", "Otto", "Ping", "Qiang", "Rainer", "Reinhard", "Rolf", "Rudolf", "Sabine",
		"Siegfried", "Sigrid", "Stefan", "Susanne", "Ulrich", "Ute", "Volker", "Walther", "Wei", "Wolfgang",
	],
	"silesia": [
		"Adam", "Agnieszka", "Alena", "Aleksander", "Andrzej", "Aneta", "Anna", "Antoni", "Arkadiusz", "Artur",
		"Balazs", "Barbora", "Bartosz", "Beata", "Bence", "Bogdan", "Bohdan", "Boleslaw", "Bronislaw", "Cezary",
		"Csaba", "Dagmara", "Dalibor", "Damian", "Dariusz", "Darius", "Dorota", "Edyta", "Elzbieta", "Emil",
		"Erika", "Eszter", "Ewa", "Filip", "Frantisek", "Gabor", "Grzegorz", "Halina", "Hana", "Hanna",
		"Helena", "Henryk", "Ildiko", "Ilona", "Ireneusz", "Istvan", "Iwona", "Jacek", "Jakub", "Jan",
		"Janina", "Janusz", "Jaromir", "Jaroslaw", "Jerzy", "Jindrich", "Jiri", "Joanna", "Jolanta", "Josef",
		"Justyna", "Kacper", "Kamil", "Kamila", "Karel", "Karolina", "Katarzyna", "Kazimierz", "Kinga", "Klara",
		"Krzysztof", "Laszlo", "Lech", "Lenka", "Leszek", "Lidia", "Lubomir", "Lucie", "Lukasz", "Maciej",
		"Magdalena", "Malgorzata", "Marcin", "Marek", "Marian", "Mariusz", "Marketa", "Marta", "Martina", "Mateusz",
		"Michal", "Miklos", "Milan", "Milosz", "Monika", "Natalia", "Nikola", "Ondrej", "Oskar", "Patryk",
		"Pawel", "Petra", "Piotr", "Radek", "Radoslaw", "Rasa", "Roman", "Szymon", "Tomasz", "Vaclav",
		"Wojciech", "Zofia", "Zoltan",
	],
	"pirates": [
		"Ace", "Ark", "Ash", "Bane", "Beck", "Bram", "Briggs", "Brock", "Cade", "Cage",
		"Cairn", "Cal", "Cass", "Chase", "Cinder", "Cobb", "Cole", "Corvo", "Cross", "Crow",
		"Dax", "Deck", "Deke", "Dorn", "Drago", "Drake", "Dusk", "Enzo", "Fenn", "Flint",
		"Gage", "Garth", "Grim", "Gunn", "Hal", "Harlan", "Hawk", "Holt", "Hound", "Jace",
		"Jack", "Jade", "Jax", "Jett", "Joss", "Kael", "Kane", "Karr", "Kestrel", "Kip",
		"Knox", "Korr", "Kyra", "Lark", "Locke", "Lynx", "Mace", "Mack", "Mara", "Maren",
		"Mire", "Moss", "Nero", "Nora", "Nyx", "Orin", "Orla", "Pace", "Pike", "Quinn",
		"Rafe", "Raze", "Reese", "Remy", "Reno", "Rhea", "Rift", "Rook", "Rourke", "Rust",
		"Sable", "Shade", "Shard", "Sloan", "Sloane", "Stark", "Steele", "Stryker", "Talia", "Talon",
		"Tark", "Thane", "Thorne", "Trace", "Vance", "Varro", "Vega", "Vesper", "Vex", "Voss",
		"Wade", "Ward", "Wren", "Wulf", "Zane", "Zara", "Zeke", "Zora",
	],
	"solarian": [
		"Aarav", "Amina", "Ananya", "Andrea", "Arjun", "Astrid", "Avery", "Ayaka", "Bilal", "Camila",
		"Carlos", "Chidi", "Chiara", "Claire", "Daiki", "Darius", "Deepak", "Diego", "Elena", "Elias",
		"Emeka", "Farah", "Fatima", "Freja", "Gabriel", "Gaurav", "Hana", "Haruka", "Hassan", "Henrik",
		"Hiroshi", "Hugo", "Ibrahim", "Imani", "Ines", "Isaac", "Ishaan", "Ivan", "Jasmine", "Javier",
		"Ji-Hoon", "Jin", "Jonas", "Julia", "Kaito", "Karim", "Kavita", "Kenji", "Kofi", "Kwame",
		"Layla", "Leila", "Leonardo", "Liam", "Linh", "Lucas", "Lucia", "Malik", "Marco", "Mariana",
		"Mateo", "Matteo", "Maya", "Meera", "Mei", "Min-Jun", "Mohamed", "Nadia", "Neha", "Ngozi",
		"Nikhil", "Nikolai", "Noah", "Noor", "Omar", "Olivia", "Paloma", "Paula", "Priya", "Rafael",
		"Rajesh", "Ren", "Rohan", "Rosa", "Rumi", "Sadia", "Salma", "Samir", "Santiago", "Sara",
		"Satoshi", "Selena", "Seo-Yeon", "Shreya", "Siddharth", "Sofia", "Soren", "Sora", "Takashi", "Tariq",
		"Tessa", "Thabo", "Tomas", "Valeria", "Vikram", "Wei", "Yael", "Yuki", "Yusuf", "Zainab",
	],
	"neutral": [
		"Aaron", "Abigail", "Aidan", "Alys", "Amos", "Bethany", "Bryce", "Caleb", "Cyrus", "Daniel",
		"Deborah", "Delia", "Eli", "Elias", "Elijah", "Eliza", "Emrys", "Ephraim", "Esther", "Ethan",
		"Ezra", "Faith", "Fenna", "Garrick", "Gideon", "Grace", "Hannah", "Hollis", "Hope", "Ian",
		"Ines", "Isaac", "Isaiah", "Jacob", "Jared", "Jeremiah", "Jesse", "Joanna", "Joel", "Jonah",
		"Jonathan", "Jordan", "Joshua", "Josiah", "Judith", "Julian", "Kestrel", "Leah", "Levi", "Linnea",
		"Lucas", "Luke", "Lydia", "Malachi", "Marek", "Martha", "Mary", "Matthew", "Micah", "Miriam",
		"Morgan", "Naomi", "Nathan", "Nathaniel", "Nehemiah", "Noah", "Nora", "Orrin", "Owen", "Petra",
		"Philip", "Priscilla", "Quill", "Rachel", "Rebecca", "Reuben", "Rosalind", "Ruth", "Samuel", "Sarah",
		"Saul", "Seth", "Simon", "Solomon", "Soren", "Susannah", "Tamar", "Tamsin", "Timothy", "Titus",
		"Tobias", "Ulric", "Vesna", "Wendell", "Xanthe", "Yusuf", "Zachariah", "Zora",
	],
}

const LAST_NAMES_BY_FACTION := {
	"manticore": [
		"Abernethy", "Aldridge", "Anstruther", "Arbuthnot", "Ashby", "Ashworth", "Bainbridge", "Balfour", "Barclay", "Barrington",
		"Beresford", "Blackwood", "Blythe", "Bradshaw", "Buchanan", "Callaghan", "Caldwell", "Cameron", "Campbell", "Carmichael",
		"Carrington", "Cavendish", "Chalmers", "Charteris", "Chetwynd", "Chichester", "Churchill", "Cochrane", "Colquhoun", "Constable",
		"Crawford", "Dalziel", "Davenport", "Devereux", "Donovan", "Douglas", "Drummond", "Dunbar", "Dundas", "Ellery",
		"Elliot", "Erskine", "Fairbairn", "Fairhaven", "Falconer", "Farquhar", "Fitzwilliam", "Fleming", "Fletcher", "Forbes",
		"Fraser", "Gallagher", "Galloway", "Gordon", "Graham", "Granger", "Grant", "Greyson", "Grosvenor", "Haldane",
		"Halloran", "Hamilton", "Harrington", "Hastings", "Hawthorne", "Haynes", "Henderson", "Home", "Houghton", "Howard",
		"Ingram", "Innes", "Irvine", "Jardine", "Kavanagh", "Kendrick", "Kennedy", "Kensington", "Kerr", "Kincaid",
		"Kingsley", "Kirkpatrick", "Langley", "Lindsay", "Livingston", "Lockhart", "Lockridge", "Lowe", "MacAllister", "MacBride",
		"MacDonald", "MacGregor", "MacIntosh", "MacKenzie", "MacLean", "MacLeod", "MacPherson", "Maitland", "Maxwell", "McCaffrey",
		"Melville", "Menzies", "Middleton", "Montague", "Montgomery", "Morrison", "Mowbray", "Munro", "Murray", "Napier",
		"Northcote", "Ogilvy", "Pembroke", "Pendelton", "Pritchard", "Radcliffe", "Ramsay", "Ravensworth", "Redmayne", "Robertson",
		"Ross", "Rutherford", "Sanderson", "Sinclair", "Somerville", "Spence", "Stewart", "Strachan", "Stuart", "Sutherland",
		"Throckmorton", "Trelawney", "Trevelyan", "Turnbull", "Underhill", "Vaughan", "Wakefield", "Wallace", "Waverly", "Wellesley",
		"Wentworth", "Whitlock", "Whitmore", "Willoughby", "Winchester", "Winterbottom", "Wolverton", "Worthington", "Wyndham", "Yarrow",
	],
	"haven": [
		"Alvarez", "Archambault", "Arnaud", "Aubert", "Auger", "Bachelet", "Barbier", "Bauer", "Beauchamp", "Beaulieu",
		"Beaumont", "Belanger", "Bellamy", "Bergeron", "Bernard", "Bertrand", "Blanchard", "Bonaparte", "Bonnet", "Bouchard",
		"Boucher", "Boulanger", "Bourgeois", "Boyer", "Bruneau", "Calderon", "Castellan", "Cavanagh", "Chabert", "Chambon",
		"Chapelle", "Charpentier", "Chauveau", "Chevalier", "Clement", "Cloutier", "Cordier", "Cote", "Courtois", "Couture",
		"Danton", "Daviau", "De La Croix", "Delacroix", "Delgado", "Demers", "Deschamps", "Desjardins", "Desrosiers", "Dion",
		"Dube", "Dubois", "Duchamp", "Dufour", "Dumont", "Duplessis", "Dupont", "Dupuis", "Durand", "Duval",
		"Fabre", "Faucher", "Favre", "Fernandez", "Ferrier", "Fontaine", "Fortier", "Fournier", "Gagnon", "Galbraith",
		"Galland", "Garnier", "Gauthier", "Gendron", "Germain", "Gervais", "Girard", "Giroux", "Gomez", "Gosselin",
		"Grenier", "Guerin", "Guillaume", "Guillot", "Hache", "Hamon", "Hardy", "Hebert", "Hernandez", "Houde",
		"Hubert", "Jacques", "Janson", "Joubert", "Labbe", "Labelle", "Lacombe", "Lacroix", "Laflamme", "Lafleur",
		"Lagarde", "Lajoie", "Lambert", "Landry", "Langlois", "Lapointe", "Laroche", "Laurent", "Lavigne", "Lavoie",
		"Leclerc", "Lefebvre", "Lefevre", "Leger", "Lemaitre", "Lemieux", "Lemoine", "Leroux", "Levesque", "Lombard",
		"Marchand", "Marchetti", "Martel", "Martin", "Masson", "Mathieu", "Menard", "Mercier", "Meunier", "Michaud",
		"Moreau", "Morel", "Morin", "Nadeau", "Navarro", "Noel", "Ortega", "Ouellet", "Paquette", "Paradis",
		"Parent", "Pelletier", "Perrot", "Picard", "Poirier", "Poitras", "Poulin", "Prevost", "Proulx", "Ramirez",
		"Renaud", "Renault", "Reynaud", "Richard", "Richer", "Rioux", "Riviere", "Roberge", "Robert", "Robespierre",
		"Roche", "Rocher", "Rousseau", "Roussel", "Roy", "Saint-Clair", "Saint-Cyr", "Salazar", "Sandoval", "Savoie",
		"Simard", "Tanguay", "Tessier", "Thibault", "Tremblay", "Turcotte", "Vachon", "Vasseur", "Vidal", "Villeneuve",
	],
	"andermani": [
		"Adler", "Albrecht", "Bauer", "Baumann", "Beck", "Becker", "Behrens", "Berger", "Bergmann", "Beyer",
		"Bock", "Boehm", "Brandt", "Braun", "Breuer", "Brinkmann", "Busch", "Cai", "Cao", "Chang",
		"Chen", "Cui", "Deng", "Dietrich", "Dong", "Döring", "Ebert", "Eckert", "Ehrlich", "Eisenhauer",
		"Engel", "Ernst", "Fan", "Feng", "Fischer", "Franke", "Fuchs", "Fu", "Gao", "Geiger",
		"Graf", "Gross", "Guo", "Haas", "Hahn", "Han", "Hartmann", "He", "Heinrich", "Herrmann",
		"Herzog", "Hoffmann", "Hofmann", "Hu", "Huang", "Huber", "Jaeger", "Jiang", "Kaiser", "Keller",
		"Klein", "Koch", "Koenig", "Koehler", "Kramer", "Krause", "Kroeger", "Krueger", "Kuhn", "Lange",
		"Lehmann", "Lei", "Li", "Liang", "Lin", "Lindemann", "Lindner", "Liu", "Lorenz", "Lu",
		"Ludwig", "Ma", "Maier", "Mao", "Meier", "Meyer", "Moeller", "Mueller", "Neumann", "Otto",
		"Pan", "Peng", "Peters", "Pfeiffer", "Pohl", "Qian", "Reinhardt", "Richter", "Roth", "Schaefer",
		"Schmid", "Schmidt", "Schmitt", "Schmitz", "Schneider", "Schoen", "Schroeder", "Schubert", "Schultz", "Schulz",
		"Schumann", "Schuster", "Schwarz", "Seidel", "Shen", "Simon", "Sommer", "Stein", "Steiner", "Steuben",
		"Sun", "Tang", "Tian", "Vogel", "Vogt", "Voigt", "von Adler", "von Berg", "von Eltz", "von Falken",
		"von Graffen", "von Kreutz", "von Lindemann", "von Richter", "von Seelow", "von Steuben", "von Waldstein", "von Zieten", "Wagner", "Walter",
		"Wang", "Weber", "Weiss", "Werner", "Winkler", "Winter", "Wolf", "Wu", "Xiao", "Xu",
		"Yang", "Ye", "Yu", "Ziegler", "Zimmermann", "Zhang", "Zhao", "Zheng", "Zhou", "Zhu",
	],
	"silesia": [
		"Adamczyk", "Balogh", "Baran", "Bartos", "Bauer", "Benes", "Bielecki", "Blazek", "Borkowski", "Brzezinski",
		"Cerny", "Chmielewski", "Cieslak", "Czajkowski", "Czarnecki", "Dabrowski", "Dolezal", "Dudek", "Dvorak", "Farkas",
		"Fiala", "Feher", "Gajewski", "Glowacki", "Gorski", "Grabowski", "Hajek", "Horak", "Horvath", "Jablonski",
		"Jakubowski", "Jankowski", "Jasinski", "Jaworski", "Jelinek", "Juhasz", "Kaczmarek", "Kaczor", "Kaminski", "Kania",
		"Karpinski", "Kasprzak", "Kis", "Kolodziej", "Konieczny", "Kovac", "Kovacs", "Kowalczyk", "Kowalski", "Kozlowski",
		"Krajewski", "Kral", "Krawczyk", "Krol", "Krupa", "Kubiak", "Kucera", "Kucharski", "Kwiatkowski", "Laskowski",
		"Lewandowski", "Lipinski", "Lis", "Lukasik", "Maciejewski", "Majewski", "Makowski", "Malinowski", "Marciniak", "Marek",
		"Markowski", "Mazur", "Mazurkiewicz", "Michalak", "Michalski", "Mikolajczyk", "Mlodzik", "Molnar", "Mroz", "Nagy",
		"Nemec", "Nemeth", "Nowak", "Nowakowski", "Nowicki", "Olah", "Olejniczak", "Olszewski", "Orlowski", "Ostrowski",
		"Pajak", "Papp", "Pawlak", "Pawlowski", "Piasecki", "Pietrzak", "Piotrowski", "Polak", "Pospisil", "Prochazka",
		"Przybylski", "Ratajczak", "Ruczka", "Rutkowski", "Ruzicka", "Rybicki", "Sadowski", "Sawicki", "Sedlacek", "Sikora",
		"Sikorski", "Skowronski", "Sobczak", "Sobolewski", "Sokolowski", "Stepien", "Svoboda", "Szabo", "Szczepanski", "Szewczyk",
		"Szymanski", "Tomaszewski", "Toth", "Urban", "Urbaniak", "Varga", "Vesely", "Walczak", "Wasilewski", "Wawrzyniak",
		"Wieczorek", "Wilk", "Wisniewski", "Witkowski", "Wlodarczyk", "Wojciechowski", "Wojcik", "Wozniak", "Wrobel", "Wroblewski",
		"Wysocki", "Zajac", "Zakrzewski", "Zalewski", "Zawadzki", "Zielinski", "Ziolkowski", "Zukowski",
	],
	"pirates": [
		"Ash", "Bane", "Barlow", "Black", "Blaine", "Boone", "Boyer", "Bragg", "Bramwell", "Briggs",
		"Brock", "Cage", "Cairn", "Caldwell", "Calloway", "Carver", "Cassidy", "Chambers", "Clawson", "Cobb",
		"Coldwell", "Cole", "Corbin", "Corvus", "Crane", "Creed", "Cross", "Crow", "Crowley", "Cutler",
		"Dagger", "Dalton", "Darrow", "Decker", "Dorn", "Drago", "Drake", "Drifter", "Dusk", "Falk",
		"Fallow", "Farrell", "Fenn", "Finch", "Fisk", "Flint", "Forge", "Fox", "Gage", "Gale",
		"Garrett", "Gault", "Glass", "Gower", "Graves", "Grim", "Grimm", "Gunn", "Hackett", "Hale",
		"Hardin", "Harlan", "Hawke", "Hayes", "Hex", "Hollow", "Holt", "Hook", "Hound", "Hurst",
		"Irons", "Jagger", "Jett", "Kaine", "Karr", "Keel", "Kessler", "Kidd", "Kincaid", "Knapp",
		"Knox", "Korr", "Krane", "Lark", "Lash", "Locke", "Lomax", "Loomis", "Lowell", "Maddox",
		"Malone", "Marrow", "Marsh", "Mercer", "Mire", "Morrow", "Nails", "Nero", "Nolan", "Nox",
		"Paine", "Parrish", "Payne", "Pike", "Pryce", "Quade", "Quill", "Raines", "Raker", "Ransom",
		"Rath", "Razor", "Reaver", "Redd", "Reeves", "Reyes", "Riker", "Ripley", "Roach", "Rook",
		"Rooke", "Rourke", "Rowe", "Rust", "Ryder", "Sable", "Savage", "Scythe", "Shade", "Sharp",
		"Shaw", "Skelly", "Slade", "Sloane", "Snare", "Sparks", "Spite", "Stark", "Steele", "Stoker",
		"Stone", "Strickland", "Stryker", "Sutton", "Talon", "Tark", "Thorn", "Thorne", "Toll", "Vane",
		"Vance", "Varro", "Vex", "Voss", "Vulture", "Wade", "Ward", "Warrick", "Wolfe", "Wraith",
		"Wreck", "Wyatt", "York", "Zane", "Zero",
	],
	"solarian": [
		"Abebe", "Acharya", "Adeyemi", "Agarwal", "Aguilar", "Ahmed", "Akiyama", "Al-Mansoor", "Almeida", "Alvarez",
		"Andersen", "Aoki", "Arias", "Asamoah", "Aziz", "Bae", "Banerjee", "Baptista", "Barros", "Bates",
		"Bello", "Benitez", "Bennett", "Bergstrom", "Bhattacharya", "Boateng", "Borges", "Caldwell", "Campos", "Cardoso",
		"Castillo", "Chakraborty", "Chatterjee", "Chavez", "Cheung", "Cho", "Choi", "Chopra", "Chowdhury", "Conti",
		"Costa", "Cruz", "Dahl", "Das", "De Luca", "Delgado", "Desai", "Diallo", "Diaz", "Dominguez",
		"Dutta", "Echeverria", "Ekstrom", "El-Amin", "Eze", "Farooq", "Ferreira", "Flores", "Fujimoto", "Gallagher",
		"Garcia", "Garg", "Ghosh", "Gomes", "Gonzalez", "Guerrero", "Gupta", "Haddad", "Hakim", "Hamid",
		"Hansen", "Hashimoto", "Hayashi", "Herrera", "Holm", "Hossain", "Ibarra", "Ibrahim", "Ikeda", "Inoue",
		"Ito", "Iyer", "Jain", "Jensen", "Jha", "Jimenez", "Johansen", "Joshi", "Kalu", "Kang",
		"Kapoor", "Kaur", "Kawakami", "Keller", "Kerr", "Khan", "Khatri", "Kim", "Kobayashi", "Kulkarni",
		"Kumar", "Kwon", "Larsen", "Le", "Lee", "Leite", "Lindqvist", "Lopes", "Lopez", "Lund",
		"Machado", "Mahajan", "Mahmood", "Malhotra", "Malik", "Marques", "Martinez", "Matsuda", "Matsumoto", "Medina",
		"Mehta", "Mendez", "Mendoza", "Mensah", "Mercer", "Miranda", "Mishra", "Mistry", "Monteiro", "Morales",
		"Moreira", "Mori", "Mukherjee", "Murakami", "Nair", "Nakamura", "Ndiaye", "Nguyen", "Nielsen", "Nogueira",
		"Nunes", "Nwosu", "Obasi", "Okafor", "Okeke", "Okonkwo", "Oliveira", "Olsen", "Osei", "Oshiro",
		"Otero", "Pacheco", "Padilla", "Pandey", "Park", "Patel", "Pereira", "Perez", "Petrov", "Pham",
		"Pillai", "Pinto", "Prasad", "Qureshi", "Rahman", "Rao", "Ramos", "Raza", "Reddy", "Ribeiro",
		"Rivera", "Rocha", "Rodrigues", "Rodriguez", "Romero", "Rossi", "Ruiz", "Saito", "Salgado", "Sanches",
		"Sanchez", "Santana", "Santos", "Sasaki", "Sato", "Saxena", "Sen", "Serrano", "Shah", "Sharma",
		"Shimizu", "Shin", "Siddiqui", "Silva", "Singh", "Sinha", "Soares", "Solis", "Song", "Sorensen",
		"Sousa", "Srivastava", "Suarez", "Subramanian", "Suzuki", "Takahashi", "Tanaka", "Tavares", "Teixeira", "Thakur",
		"Tiwari", "Torres", "Toure", "Tran", "Trivedi", "Ueno", "Vargas", "Vasquez", "Vega", "Verma",
		"Vieira", "Volkov", "Watanabe", "Yadav", "Yamada", "Yamaguchi", "Yamamoto", "Yoon", "Yoshida", "Zayed",
	],
	"neutral": [
		"Abernethy", "Ackerman", "Adair", "Adamson", "Albright", "Alden", "Alexander", "Alvarez", "Amos", "Andersen",
		"Armitage", "Armstrong", "Ashford", "Atkins", "Atkinson", "Babcock", "Bailey", "Baird", "Baldwin", "Ballard",
		"Bancroft", "Bannister", "Barker", "Barlow", "Barnes", "Barrett", "Barton", "Baxter", "Beckett", "Bell",
		"Bennett", "Benson", "Bentley", "Bishop", "Blackburn", "Blackwood", "Blake", "Blanchard", "Bowman", "Boyd",
		"Bradford", "Bradley", "Brennan", "Brewer", "Bridges", "Briggs", "Brooks", "Buchanan", "Burgess", "Burke",
		"Burnett", "Burns", "Burton", "Butler", "Byrne", "Calder", "Caldwell", "Callahan", "Calvert", "Cameron",
		"Campbell", "Carey", "Carlisle", "Carmichael", "Carpenter", "Carr", "Carroll", "Carson", "Carter", "Carver",
		"Castellan", "Chambers", "Chandler", "Chapman", "Chase", "Chester", "Childers", "Christensen", "Clancy", "Clark",
		"Clayton", "Clements", "Clifford", "Cobb", "Cochran", "Cole", "Coleman", "Collier", "Collins", "Compton",
		"Conner", "Conway", "Cooke", "Cooper", "Copeland", "Corbin", "Corcoran", "Cordova", "Corwin", "Costello",
		"Cotton", "Coulter", "Courtney", "Cowan", "Cox", "Craig", "Crandall", "Crawford", "Crosby", "Cross",
		"Cunningham", "Curtis", "Dalton", "Daniels", "Davenport", "Davidson", "Dawson", "Day", "Dean", "Delaney",
		"Dempsey", "Denny", "Dixon", "Donnelly", "Donovan", "Doyle", "Drake", "Drummond", "Dudley", "Duffy",
		"Duncan", "Dunlap", "Dunn", "Durham", "Dyer", "Eaton", "Edwards", "Ellery", "Elliott", "Ellis",
		"Emerson", "England", "Erickson", "Evans", "Fairhaven", "Falkner", "Farley", "Farmer", "Farrell", "Ferguson",
		"Fields", "Finch", "Finley", "Fisher", "Fitzgerald", "Fleming", "Fletcher", "Floyd", "Flynn", "Ford",
		"Forrest", "Foster", "Fowler", "Fox", "Franklin", "Fraser", "Frazier", "Freeman", "French", "Frost",
		"Fuller", "Gaines", "Gallagher", "Galloway", "Gamble", "Gardner", "Garner", "Garrett", "Garrison", "Gates",
		"George", "Gibbons", "Gibbs", "Gibson", "Gilbert", "Gill", "Gillespie", "Gilmore", "Glenn", "Glover",
		"Godwin", "Goff", "Golden", "Goodman", "Goodwin", "Gordon", "Gould", "Graham", "Granger", "Grant",
		"Graves", "Gray", "Green", "Greene", "Greer", "Gregory", "Griffin", "Griffith", "Grimes", "Gross",
		"Guthrie", "Hale", "Haley", "Hall", "Halloran", "Hampton", "Hancock", "Hanley", "Hanna", "Hanson",
		"Hardin", "Harding", "Hardy", "Harmon", "Harper", "Harrell", "Harrington", "Harris", "Harrison", "Hart",
		"Hartman", "Harvey", "Harwood", "Hastings", "Hatcher", "Hatfield", "Hawkins", "Hawthorne", "Hayden", "Hayes",
		"Haynes", "Hays", "Heath", "Henderson", "Hendricks", "Hendrix", "Henry", "Hensley", "Henson", "Herring",
		"Hester", "Hewitt", "Hickman", "Hicks", "Higgins", "Hill", "Hines", "Hinton", "Hobbs", "Hodge",
		"Hodges", "Hoffman", "Hogan", "Holbrook", "Holcomb", "Holden", "Holder", "Holland", "Holley", "Holloway",
		"Holman", "Holmes", "Holt", "Hood", "Hooper", "Hoover", "Hopkins", "Hopper", "Horn", "Horne",
		"Horton", "House", "Houston", "Howard", "Howe", "Howell", "Hubbard", "Huber", "Hudson", "Huff",
		"Huffman", "Hughes", "Hull", "Humphrey", "Hunt", "Hunter", "Hurley", "Hurst", "Hutchinson", "Hyde",
		"Ingram", "Irvin", "Irvine", "Irwin", "Jackson", "Jacobs", "Jacobson", "James", "Jarvis", "Jefferson",
		"Jenkins", "Jennings", "Jensen", "Jimenez", "Johns", "Johnson", "Johnston", "Jones", "Jordan", "Joseph",
		"Joyce", "Joyner", "Juarez", "Justice", "Kane", "Kauffman", "Keith", "Keller", "Kelley", "Kelly",
		"Kemp", "Kendall", "Kendrick", "Kennedy", "Kenney", "Kent", "Kerr", "Key", "Kidd", "Kilgore",
		"Kim", "Kimball", "King", "Kinney", "Kirby", "Kirk", "Kirkland", "Kirkpatrick", "Kiser", "Klein",
		"Kline", "Knapp", "Knight", "Knowles", "Knox", "Koch", "Kramer", "Lamb", "Lambert", "Lancaster",
		"Landry", "Lane", "Lang", "Langford", "Langley", "Lankford", "Larkin", "Larsen", "Larson", "Law",
		"Lawrence", "Lawson", "Layton", "Leach", "Leavitt", "Leblanc", "Ledbetter", "Lee", "Lemons", "Leonard",
		"Lester", "Levine", "Levy", "Lewis", "Lindsey", "Little", "Livingston", "Lloyd", "Locke", "Lockhart",
		"Lockridge", "Logan", "London", "Long", "Loomis", "Lopez", "Lott", "Love", "Lowe", "Lowery",
		"Lucas", "Luna", "Lusk", "Lutz", "Lyle", "Lynch", "Lynn", "Lyon", "Lyons", "MacDonald",
		"MacLeod", "Maddox", "Madison", "Mahan", "Mahoney", "Malone", "Maloney", "Manning", "Marchetti", "Marion",
		"Markham", "Marks", "Marsh", "Marshall", "Martin", "Mason", "Massey", "Mathews", "Mathis", "Matthews",
		"Maxwell", "May", "Maynard", "Mayo", "Mays", "McAllister", "McBride", "McCain", "McCall", "McCarthy",
		"McCartney", "McCarty", "McClain", "McClellan", "McClure", "McConnell", "McCormick", "McCoy", "McCracken", "McCullough",
		"McDaniel", "McDonald", "McDowell", "McFadden", "McFarland", "McGee", "McGowan", "McGrath", "McGuire", "McIntosh",
		"McIntyre", "McKay", "McKee", "McKenzie", "McKinney", "McKnight", "McLaughlin", "McLean", "McLeod", "McMahon",
		"McMillan", "McMullen", "McNamara", "McNeil", "McPherson", "Meadows", "Medina", "Meeks", "Melton", "Mercer",
		"Merchant", "Meredith", "Merrill", "Merritt", "Meyer", "Michael", "Middleton", "Miles", "Miller", "Mills",
		"Milner", "Milton", "Minor", "Mitchell", "Mixon", "Mobley", "Monroe", "Montgomery", "Moody", "Moon",
		"Mooney", "Moore", "Moran", "Moreland", "Moreno", "Morgan", "Morley", "Morris", "Morrison", "Morrow",
		"Morse", "Morton", "Moseley", "Mosley", "Moss", "Moyer", "Mueller", "Mullins", "Munroe", "Murdock",
		"Murphy", "Murray", "Myers", "Nance", "Napier", "Nash", "Naylor", "Neal", "Neff", "Neil",
		"Nelson", "Nesbitt", "Neville", "Newell", "Newman", "Newsom", "Newton", "Nichols", "Nicholson", "Nixon",
		"Noble", "Noel", "Nolan", "Noland", "Nolen", "Norris", "North", "Northcote", "Norton", "Norwood",
		"Nunn", "O'Brien", "O'Connor", "O'Donnell", "O'Malley", "O'Neal", "O'Neill", "O'Reilly", "Oakes", "Oakley",
		"Oates", "Odom", "Ogden", "Ogilvy", "Okafor", "Oldham", "Oliver", "Olsen", "Olson", "Orr",
		"Osborn", "Osborne", "Owen", "Owens", "Pace", "Pack", "Packard", "Page", "Paige", "Paine",
		"Painter", "Palmer", "Parish", "Park", "Parker", "Parks", "Parr", "Parrish", "Parson", "Parsons",
		"Partridge", "Pate", "Patel", "Patrick", "Patten", "Patterson", "Patton", "Paul", "Payne", "Payton",
		"Peabody", "Peace", "Peacock", "Peak", "Pearce", "Pearson", "Pease", "Peck", "Pedersen", "Peel",
		"Pell", "Pelton", "Pemberton", "Pence", "Pendelton", "Penn", "Pennington", "Peoples", "Perkins", "Perry",
		"Peters", "Petersen", "Peterson", "Pettit", "Petty", "Phelps", "Phillips", "Phipps", "Pickens", "Pickering",
		"Pickett", "Pierce", "Pierson", "Pike", "Pilgrim", "Pinkerton", "Piper", "Pitcher", "Pitt", "Pittman",
		"Pitts", "Platt", "Poe", "Pointer", "Pollard", "Pollock", "Ponder", "Poole", "Poor", "Pope",
		"Porter", "Posey", "Post", "Potter", "Potts", "Powel", "Powell", "Power", "Powers", "Prater",
		"Prather", "Pratt", "Prescott", "Pressley", "Preston", "Price", "Pridgen", "Priest", "Prince", "Pritchard",
		"Pritchett", "Proctor", "Pruitt", "Pryor", "Puckett", "Pugh", "Purcell", "Purdy", "Putnam", "Pyle",
		"Quade", "Quarles", "Quayle", "Queen", "Quick", "Quigley", "Quillen", "Quinn", "Radcliffe", "Rader",
		"Radford", "Ragland", "Raines", "Rainey", "Raley", "Ralston", "Ramey", "Ramirez", "Ramos", "Ramsey",
		"Randall", "Randolph", "Raney", "Rankin", "Ransom", "Ratcliff", "Ratliff", "Ravensworth", "Rawlings", "Rawls",
		"Ray", "Rayburn", "Raymond", "Read", "Reagan", "Reason", "Rector", "Redd", "Redden", "Redding",
		"Redman", "Redmond", "Reed", "Reeder", "Reese", "Reeve", "Reeves", "Regan", "Reid", "Reilly",
		"Reinhart", "Renfro", "Reno", "Reyes", "Reynolds", "Rhea", "Rhodes", "Rice", "Rich", "Richard",
		"Richards", "Richardson", "Richey", "Richmond", "Richter", "Rickard", "Ricketts", "Rickman", "Ricks", "Riddle",
		"Ridenour", "Rider", "Ridge", "Ridgeway", "Ridley", "Riggs", "Riley", "Rinehart", "Ring", "Ripley",
		"Ritchie", "Ritter", "Rivers", "Roach", "Roark", "Robb", "Robbins", "Roberson", "Robert", "Roberts",
		"Robertson", "Robins", "Robinson", "Robison", "Robles", "Robson", "Roche", "Rockwell", "Rodgers", "Rodriguez",
		"Roe", "Rogers", "Roland", "Rollins", "Roman", "Romero", "Roney", "Rook", "Rooney", "Root",
		"Roper", "Rose", "Ross", "Rosser", "Rossi", "Roth", "Rouse", "Rousseau", "Rowan", "Rowe",
		"Rowland", "Rowley", "Roy", "Royal", "Royalty", "Royster", "Ruby", "Rucker", "Rudd", "Rudolph",
		"Ruff", "Ruffin", "Rugg", "Runyon", "Rupert", "Rush", "Rushing", "Russ", "Russell", "Russo",
		"Rust", "Ruth", "Rutherford", "Rutledge", "Ryan", "Ryder", "Ryle", "Sackett", "Sadler", "Sage",
		"Salazar", "Salisbury", "Salmon", "Salter", "Sample", "Samples", "Sampson", "Sams", "Samson", "Samuels",
		"Sanborn", "Sanchez", "Sanders", "Sanderson", "Sandlin", "Sandoval", "Sands", "Sanford", "Sapp", "Sargent",
		"Satterfield", "Saunders", "Savage", "Sawyer", "Saxon", "Saylor", "Scales", "Scarborough", "Schaefer", "Schaeffer",
		"Schaffer", "Schell", "Schenk", "Schiller", "Schmidt", "Schmitt", "Schneider", "Schofield", "Schrader", "Schreiber",
		"Schroeder", "Schubert", "Schuler", "Schultz", "Schulz", "Schumacher", "Schumann", "Schuster", "Schwab", "Schwartz",
		"Schwarz", "Scoggins", "Scott", "Scribner", "Scruggs", "Seabolt", "Seagraves", "Seal", "Seale", "Seals",
		"Seaman", "Searcy", "Searle", "Sears", "Seaton", "Seay", "Sebastian", "Secrest", "See", "Seifert",
		"Self", "Sell", "Sellers", "Sells", "Seltzer", "Senter", "Sergeant", "Serrano", "Sessions", "Settle",
		"Settles", "Sevier", "Seward", "Sewell", "Sexton", "Seymour", "Shackelford", "Shade", "Shaeffer", "Shafer",
		"Shaffer", "Shank", "Shanks", "Shannon", "Sharp", "Sharpe", "Shaver", "Shaw", "Shea", "Shearer",
		"Shedd", "Sheehan", "Sheets", "Sheffield", "Shelby", "Sheldon", "Shell", "Shelley", "Shelton", "Shepard",
		"Shepherd", "Sheppard", "Sheridan", "Sherman", "Sherrill", "Sherrod", "Sherwood", "Shields", "Shipley", "Shipman",
		"Shipp", "Shirley", "Shively", "Shoemaker", "Shook", "Shore", "Shores", "Short", "Shorter", "Shoulders",
		"Shrader", "Shrewsbury", "Shropshire", "Shuler", "Shull", "Shultz", "Shumaker", "Shuman", "Shumate", "Sides",
		"Siegel", "Sikes", "Siler", "Sills", "Silva", "Silver", "Silvers", "Simmonds", "Simmons", "Simms",
		"Simon", "Simons", "Simonson", "Simpkins", "Simpson", "Sims", "Sinclair", "Singer", "Singleton", "Sink",
		"Sisk", "Sites", "Six", "Sizemore", "Skaggs", "Skeens", "Skelton", "Skidmore", "Skinner", "Skipper",
		"Slack", "Slade", "Slagle", "Slate", "Slater", "Slaughter", "Slayton", "Sledge", "Sloan", "Sloane",
		"Slocum", "Slone", "Small", "Smalley", "Smallwood", "Smart", "Smiley", "Smith", "Smithson", "Smothers",
		"Smyth", "Smythe", "Snead", "Sneed", "Snell", "Snider", "Snodgrass", "Snow", "Snowden", "Snyder",
		"Solberg", "Solis", "Solomon", "Somers", "Somerville", "Sommer", "Sommers", "Sorensen", "Sorenson", "Sorrell",
		"Sorrells", "Sosa", "Soto", "Southerland", "Southern", "Southard", "Sowell", "Sowers", "Spain", "Spalding",
		"Spangler", "Spann", "Sparks", "Sparrow", "Spaulding", "Spear", "Spearman", "Spears", "Speed", "Speer",
		"Speers", "Spell", "Spellman", "Spence", "Spencer", "Spicer", "Spiegel", "Spikes", "Spillman", "Spinks",
		"Spinner", "Spivey", "Spooner", "Spradlin", "Sprague", "Spriggs", "Springer", "Sprinkle", "Sprouse", "Spruill",
		"Spurgeon", "Spurlock", "Squires", "St. Clair", "St. John", "Stacey", "Stack", "Stacy", "Stafford", "Staggs",
		"Stahl", "Staley", "Stallings", "Stallworth", "Stamper", "Stamps", "Stanfield", "Stanford", "Stanley", "Stanton",
		"Staples", "Stapleton", "Stark", "Starkey", "Starks", "Starling", "Starnes", "Starr", "Staton", "Stauffer",
		"Steadman", "Stearns", "Steed", "Steel", "Steele", "Steen", "Steffens", "Stegall", "Stein", "Steinberg",
		"Steiner", "Stephens", "Stephenson", "Stepp", "Sterling", "Stern", "Stevens", "Stevenson", "Steward", "Stewart",
		"Stiles", "Still", "Stillwell", "Stilwell", "Stine", "Stinson", "Stitt", "Stock", "Stockton", "Stoddard",
		"Stokes", "Stone", "Stoner", "Stout", "Stover", "Stowe", "Stowers", "Strain", "Strange", "Stratton",
		"Strauss", "Street", "Streeter", "Strickland", "Stringer", "Strong", "Strother", "Stroud", "Stroup", "Stovall",
		"Stuart", "Stubblefield", "Stubbs", "Stuckey", "Stull", "Stump", "Sturgill", "Sturgis", "Styles", "Suarez",
		"Sublett", "Sudduth", "Suggs", "Sullivan", "Summers", "Sumner", "Sumpter", "Sunderland", "Sutcliffe", "Sutherland",
		"Sutphin", "Sutter", "Sutton", "Swafford", "Swain", "Swan", "Swann", "Swanson", "Swartz", "Swearingen",
		"Sweeney", "Sweet", "Swenson", "Swift", "Swindell", "Swindle", "Swinney", "Swisher", "Switzer", "Swords",
		"Sykes", "Sylvester", "Symonds", "Tabor", "Tackett", "Taft", "Taggart", "Talbert", "Talbot", "Talbott",
		"Taliaferro", "Talley", "Tallman", "Tanner", "Tanton", "Tapley", "Tapp", "Tarbox", "Tarleton", "Tarpley",
		"Tarr", "Tarver", "Tate", "Tatum", "Taylor", "Teague", "Teal", "Teasley", "Tedder", "Teel",
		"Temple", "Templeton", "Tennant", "Tenney", "Terrell", "Terrill", "Terry", "Tester", "Thacker", "Tharp",
		"Thatcher", "Thayer", "Thibodeaux", "Thomas", "Thomason", "Thompson", "Thomson", "Thorn", "Thornburg", "Thorne",
		"Thornhill", "Thornton", "Thorp", "Thorpe", "Thrash", "Thrasher", "Threadgill", "Thrift", "Throckmorton", "Thrower",
		"Thurman", "Thurston", "Tibbs", "Tidwell", "Tiemann", "Tierney", "Tillery", "Tilley", "Tillman", "Tilton",
		"Timberlake", "Timm", "Timmons", "Tindall", "Tiner", "Tingle", "Tinker", "Tinsley", "Tipton", "Tisdale",
		"Titus", "Tobias", "Tobin", "Todd", "Tolbert", "Toler", "Toles", "Toliver", "Tolley", "Tolliver",
		"Tomlin", "Tomlinson", "Tompkins", "Toney", "Toole", "Toombs", "Toomey", "Topham", "Topping", "Torgerson",
		"Torrence", "Torres", "Toth", "Totten", "Touchstone", "Toussaint", "Towers", "Towle", "Towne", "Towner",
		"Townes", "Towns", "Townsend", "Tracy", "Trafton", "Trail", "Trammell", "Tran", "Trapp", "Trask",
		"Travis", "Traylor", "Treadway", "Treadwell", "Treat", "Trejo", "Tremain", "Tremblay", "Trent", "Trevelyan",
		"Trevino", "Tribble", "Trice", "Trickett", "Trigg", "Trimble", "Triplett", "Tripp", "Trivett", "Trotter",
		"Trout", "Troutman", "Trowbridge", "Troxell", "Troy", "True", "Trueblood", "Truett", "Truitt", "Trujillo",
		"Trull", "Truman", "Trumbull", "Trump", "Tubb", "Tubbs", "Tuck", "Tucker", "Tudor", "Tufts",
		"Tuggle", "Tull", "Tullis", "Tully", "Tunnell", "Tunstall", "Turley", "Turman", "Turnage", "Turnbow",
		"Turnbull", "Turner", "Turney", "Turpin", "Tutt", "Tuttle", "Tweed", "Twiggs", "Twyman", "Tye",
		"Tyler", "Tyndall", "Tyner", "Tyree", "Tyson", "Ulmer", "Ulrich", "Underhill", "Underwood", "Unger",
		"Upchurch", "Upham", "Upson", "Upton", "Urban", "Usher", "Ussery", "Utley", "Vail", "Valdez",
		"Valentine", "Valle", "Vance", "Vanderbilt", "Vandergriff", "Vandiver", "Vandyke", "Vann", "Vannoy", "Vanover",
		"Varela", "Vargas", "Varner", "Varney", "Varnado", "Vassar", "Vaughan", "Vaughn", "Vaught", "Vazquez",
		"Veal", "Veatch", "Vega", "Velasquez", "Velazquez", "Venable", "Vermeer", "Vermillion", "Vernon", "Vest",
		"Vestal", "Vick", "Vickers", "Vickery", "Vidal", "Vierra", "Villanueva", "Villarreal", "Vincent", "Vines",
		"Vining", "Vinson", "Vinton", "Vogel", "Vogt", "Volk", "Volz", "Voss", "Waddell", "Wade",
		"Wadkins", "Wadsworth", "Waggoner", "Wagner", "Wagoner", "Wahl", "Wainwright", "Waite", "Waites", "Wakefield",
		"Walden", "Waldron", "Walker", "Wall", "Wallace", "Waller", "Walling", "Wallis", "Walls", "Walsh",
		"Walter", "Walters", "Walton", "Wampler", "Ward", "Warden", "Wardlaw", "Ware", "Warfield", "Waring",
		"Warner", "Warren", "Warrick", "Washburn", "Washington", "Wasson", "Waterman", "Waters", "Watkins", "Watson",
		"Watt", "Watters", "Watts", "Waugh", "Waverly", "Way", "Wayland", "Wayne", "Weathers", "Weatherspoon",
		"Weaver", "Webb", "Webber", "Weber", "Webster", "Weddle", "Weeks", "Weems", "Wehner", "Weir",
		"Weiss", "Welborn", "Welch", "Weldon", "Weller", "Wellman", "Wells", "Welsh", "Wendell", "Wentworth",
		"Werner", "Wertz", "Wesley", "Wesson", "West", "Westbrook", "Westmoreland", "Weston", "Wetherell", "Wetzel",
		"Whalen", "Whaley", "Wharton", "Wheat", "Wheatley", "Wheeler", "Whelan", "Whetstone", "Whiddon", "Whipple",
		"Whisenant", "Whitaker", "White", "Whitehead", "Whitehurst", "Whiteman", "Whiteside", "Whitfield", "Whiting", "Whitley",
		"Whitlock", "Whitman", "Whitmire", "Whitmore", "Whitney", "Whitt", "Whittaker", "Whitted", "Whittington", "Whittle",
		"Whitworth", "Wicker", "Wickham", "Wicks", "Widener", "Widner", "Wiggins", "Wiggs", "Wilbanks", "Wilber",
		"Wilborn", "Wilbur", "Wilburn", "Wilcox", "Wild", "Wilde", "Wilder", "Wiles", "Wiley", "Wilhelm",
		"Wilkerson", "Wilkes", "Wilkie", "Wilkins", "Wilkinson", "Willard", "Willbanks", "Willett", "Willey", "Williams",
		"Williamson", "Williford", "Willis", "Willoughby", "Wills", "Wilmot", "Wilson", "Wilt", "Wimberly", "Wimer",
		"Winchester", "Windham", "Windsor", "Wine", "Winfrey", "Wing", "Wingate", "Wingfield", "Winkle", "Winkler",
		"Winn", "Winningham", "Winslow", "Winstead", "Winston", "Winter", "Winters", "Wirth", "Wisdom", "Wise",
		"Wiseman", "Wishart", "Witcher", "Withers", "Witherspoon", "Witt", "Witten", "Wofford", "Wolf", "Wolfe",
		"Wolff", "Wolford", "Womack", "Womble", "Wood", "Woodall", "Woodard", "Woodbury", "Woodcock", "Wooden",
		"Woodfin", "Woodford", "Woodhull", "Woodman", "Woodruff", "Woods", "Woodson", "Woodward", "Woody", "Woolard",
		"Wooldridge", "Woolf", "Woolfolk", "Woolley", "Woolridge", "Wooten", "Wootten", "Word", "Worden", "Workman",
		"Worley", "Worrall", "Worrell", "Worsham", "Worth", "Wortham", "Worthen", "Worthington", "Wray", "Wren",
		"Wright", "Wyatt", "Wyche", "Wylie", "Wyman", "Wynn", "Wynne", "Yancey", "Yancy", "Yarbrough",
		"Yarborough", "Yard", "Yarrow", "Yates", "Yeager", "Yearwood", "Yeary", "Yeats", "Yeoman", "Yerkes",
		"Yoakum", "Yocom", "Yoder", "Yokley", "Yopp", "York", "Youmans", "Young", "Youngblood", "Younger",
		"Youngs", "Yount", "Zabel", "Zachary", "Zahn", "Zale", "Zane", "Zapata", "Zavala", "Zeigler",
		"Zeller", "Ziegler", "Zimmer", "Zimmerman", "Zink", "Zinn", "Zion", "Zorn", "Zuber", "Zucker",
	],
}

const PIRATE_CALLSIGNS := [
	"'Red'", "'Iron'", "'Ghost'", "'Viper'", "'Cold'", "'Black'", "'Razor'", "'Ash'", "'Drift'",
	"'Brimstone'", "'Wreck'", "'Dagger'", "'Cinder'", "'Rook'", "'Jackal'", "'Specter'", "'Fang'", "'Grim'",
	"'Rust'", "'Hollow'", "'Scythe'", "'Shade'", "'Bane'", "'Hound'", "'Flare'", "'Shatter'", "'Kraken'",
	"'Spite'", "'Vulture'", "'Sable'", "'Gale'", "'Quicksilver'", "'Scorpion'", "'Mantis'", "'Corsair'", "'Wraith'",
	"'Crow'", "'Pike'", "'Reaver'", "'Wolf'", "'Ember'", "'Fury'", "'Mire'", "'Nails'", "'Shrike'",
]


static func normalize_faction(faction_id: String) -> String:
	var raw := faction_id.strip_edges().to_lower()
	match raw:
		"manticore", "rmn":
			return "manticore"
		"haven", "prn", "rhn":
			return "haven"
		"andermani", "ian":
			return "andermani"
		"silesia", "scn":
			return "silesia"
		"pirate", "pirates", "pir", "corsair":
			return "pirates"
		"solarian", "solarian_league", "sol", "sln":
			return "solarian"
		_:
			return "neutral"


static func normalize_gender(g: String) -> String:
	var raw: String = g.strip_edges().to_lower()
	if raw == "m" or raw == "male":
		return "m"
	if raw == "f" or raw == "female":
		return "f"
	return ""


static func _ensure_gender_lookup() -> void:
	if not _gender_lookup_cache.is_empty():
		return
	for fk in FACTION_KEYS:
		var m_arr: Array = FIRST_NAMES_MALE_BY_FACTION.get(fk, []) as Array
		for nm in m_arr:
			_gender_lookup_cache[str(nm).to_lower()] = "m"
		var f_arr: Array = FIRST_NAMES_FEMALE_BY_FACTION.get(fk, []) as Array
		for nm in f_arr:
			_gender_lookup_cache[str(nm).to_lower()] = "f"
	# Common honorific / lore first names used in presets or rare characters
	for m_extra in ["honor"]:
		_gender_lookup_cache[str(m_extra)] = "f"
	for m_ex in ["hamish", "alistair", "thomas", "javier", "klaus", "roderick", "edward", "arthur", "charles", "william", "james", "michael", "david", "robert", "john", "marcus", "victor", "gustav", "heinrich", "wolfgang", "pavel", "dmitri"]:
		_gender_lookup_cache[str(m_ex)] = "m"
	for f_ex in ["elizabeth", "victoria", "michelle", "sarah", "claire", "helen", "catherine", "katherine", "anne", "anna", "maria", "elena", "sophia", "sonja", "ester", "alice", "emily", "laura", "rachel", "hannah", "nadia"]:
		_gender_lookup_cache[str(f_ex)] = "f"


static func infer_gender_from_name(full_name: String) -> String:
	_ensure_gender_lookup()
	var cleaned: String = full_name.strip_edges()
	if cleaned == "":
		return ""
	var parts: PackedStringArray = cleaned.split(" ", false)
	if parts.is_empty():
		return ""
	var idx: int = 0
	var titles := ["adm", "adm.", "radm", "vadm", "fadm", "capt", "capt.", "cdr", "cdr.", "lcdr", "lt", "lt.", "ens", "cmdr", "sir", "dame", "lady", "lord", "citizen", "gen", "gen."]
	while idx < parts.size() and titles.has(str(parts[idx]).to_lower()):
		idx += 1
	if idx >= parts.size():
		return ""
	var first_tok: String = str(parts[idx]).strip_edges().to_lower()
	if _gender_lookup_cache.has(first_tok):
		return str(_gender_lookup_cache[first_tok])
	return ""


static func first_names_for(faction_id: String) -> Array:
	var fk := normalize_faction(faction_id)
	return FIRST_NAMES_BY_FACTION.get(fk, FIRST_NAMES_BY_FACTION["neutral"]) as Array


static func first_names_for_gender(faction_id: String, gender: String) -> Array:
	var fk := normalize_faction(faction_id)
	var g := normalize_gender(gender)
	if g == "m":
		return FIRST_NAMES_MALE_BY_FACTION.get(fk, FIRST_NAMES_MALE_BY_FACTION["neutral"]) as Array
	if g == "f":
		return FIRST_NAMES_FEMALE_BY_FACTION.get(fk, FIRST_NAMES_FEMALE_BY_FACTION["neutral"]) as Array
	return first_names_for(fk)


static func last_names_for(faction_id: String) -> Array:
	var fk := normalize_faction(faction_id)
	return LAST_NAMES_BY_FACTION.get(fk, LAST_NAMES_BY_FACTION["neutral"]) as Array


static func _pick_idx(pool_size: int, rng: RandomNumberGenerator) -> int:
	if pool_size <= 1:
		return 0
	if rng != null:
		return rng.randi_range(0, pool_size - 1)
	return randi() % pool_size


static func _roll_pct(rng: RandomNumberGenerator) -> int:
	if rng != null:
		return rng.randi_range(1, 100)
	return (randi() % 100) + 1


static func roll_name_with_gender(faction_id: String = "", rng: RandomNumberGenerator = null, used_names: Dictionary = {}, forced_gender: String = "") -> Dictionary:
	var fk := normalize_faction(faction_id)
	var g := normalize_gender(forced_gender)
	if g == "":
		g = "m" if _roll_pct(rng) <= 50 else "f"
	var firsts: Array = first_names_for_gender(fk, g)
	var lasts: Array = last_names_for(fk)
	if firsts.is_empty() or lasts.is_empty():
		return {"name": "Alys Abernethy" if g == "f" else "Alistair Abernethy", "gender": g}
	var best := ""
	for _attempt in range(12):
		var fn := str(firsts[_pick_idx(firsts.size(), rng)])
		var ln := str(lasts[_pick_idx(lasts.size(), rng)])
		var candidate := ""
		if fk == "manticore" and lasts.size() >= 4 and _roll_pct(rng) <= 8:
			var ln2 := str(lasts[_pick_idx(lasts.size(), rng)])
			if ln2 != ln and not ln.contains("-") and not ln2.contains("-"):
				ln = "%s-%s" % [ln, ln2]
			candidate = "%s %s" % [fn, ln]
		elif fk == "pirates" and not PIRATE_CALLSIGNS.is_empty() and _roll_pct(rng) <= 30:
			var cs := str(PIRATE_CALLSIGNS[_pick_idx(PIRATE_CALLSIGNS.size(), rng)])
			candidate = "%s %s %s" % [fn, cs, ln]
		else:
			candidate = "%s %s" % [fn, ln]
		best = candidate
		if used_names.is_empty() or not used_names.has(candidate):
			return {"name": candidate, "gender": g}
	return {"name": best, "gender": g}


static func roll_name(faction_id: String = "", rng: RandomNumberGenerator = null, used_names: Dictionary = {}, gender: String = "") -> String:
	var res: Dictionary = roll_name_with_gender(faction_id, rng, used_names, gender)
	return str(res.get("name", "Alys Abernethy"))


static func pool_stats() -> Dictionary:
	var by_faction := {}
	var total_first := 0
	var total_last := 0
	var total_combos := 0
	for fk in FACTION_KEYS:
		var fn_n: int = (FIRST_NAMES_BY_FACTION.get(fk, []) as Array).size()
		var ln_n: int = (LAST_NAMES_BY_FACTION.get(fk, []) as Array).size()
		var combos: int = fn_n * ln_n
		total_first += fn_n
		total_last += ln_n
		total_combos += combos
		by_faction[fk] = {"first": fn_n, "last": ln_n, "combos": combos}
	return {
		"by_faction": by_faction,
		"total_first": total_first,
		"total_last": total_last,
		"total_combos": total_combos,
		"pirate_callsigns": PIRATE_CALLSIGNS.size(),
	}
