class_name Names
extends RefCounted

# What strangers are called: a first name and a last one, worked out from their number, so every PC agrees. Whoever we've met
# has theirs kept (Known), so these lists can grow or change and nobody we know is renamed. Nobody has the name of anyone
# with a shop in town, or a name in NEVER, and there's nothing the pixel letters can't draw. A last name that's rude after a
# lot of the first ones isn't here at all.

const FIRST := {
	"male": [
		"Aaron", "Abdul", "Adam", "Aidan", "Ajay", "Alan", "Aleks", "Allan", "Amir", "Andy", "Angus", "Anil", "Anton", "Archie", "Arjun", "Arthur", "Barry",
		"Ben", "Bernie", "Bilal", "Blake", "Bogdan", "Brad", "Brendan", "Brett", "Bruce", "Bruno", "Callum", "Cam", "Carlo", "Cedric", "Chen", "Chris",
		"Clancy", "Clive", "Colin", "Craig", "Curtis", "Dale", "Damo", "Danny", "Darcy", "Darren", "Dave", "Dean", "Declan", "Dennis", "Deepak", "Des",
		"Dimitri", "Dinesh", "Doug", "Duncan", "Dylan", "Ed", "Eddie", "Eli", "Emil", "Enzo", "Eric", "Errol", "Ethan", "Ewan", "Farid", "Felix", "Finn",
		"Francis", "Frank", "Fred", "Gary", "Gavin", "Gaz", "Gino", "Glen", "Goran", "Graeme", "Grant", "Greg", "Guido", "Guy", "Hamish", "Harry", "Harvey",
		"Hassan", "Henry", "Hugh", "Hugo", "Ian", "Imran", "Ivan", "Jack", "Jai", "Jake", "Jamal", "Jarrod", "Jason", "Jeff", "Jerome", "Jim", "Joe",
		"Joel", "Jonah", "Josh", "Karim", "Keith", "Ken", "Kev", "Khalid", "Kieran", "Kim", "Kirk", "Kumar", "Kurt", "Kyle", "Lachlan", "Lance", "Lars",
		"Laurie", "Lee", "Len", "Leo", "Les", "Liam", "Lionel", "Lloyd", "Lou", "Luca", "Luke", "Mal", "Manny", "Marco", "Mario", "Mark", "Marty", "Matt",
		"Max", "Merv", "Mick", "Mike", "Milan", "Minh", "Mitch", "Murray", "Nathan", "Neil", "Neville", "Nick", "Nico", "Nigel", "Noah", "Noel", "Norm",
		"Omar", "Oscar", "Otto", "Owen", "Pablo", "Pat", "Paul", "Pedro", "Pete", "Phil", "Pran", "Quinn", "Raj", "Ralph", "Ravi", "Reece", "Reg", "Rex",
		"Rhys", "Ricky", "Rob", "Rod", "Roger", "Rohan", "Ron", "Ross", "Rowan", "Roy", "Russ", "Ryan", "Sam", "Sanjay", "Scott", "Sean", "Seb", "Shane",
		"Sid", "Simon", "Sione", "Stan", "Stavros", "Steve", "Stu", "Taj", "Tariq", "Ted", "Terry", "Theo", "Tim", "Toby", "Tom", "Tony", "Travis", "Trent",
		"Trev", "Troy", "Tuan", "Tyler", "Vic", "Vijay", "Vince", "Viktor", "Vinh", "Warren", "Warwick", "Wayne", "Will", "Xavier", "Yusuf", "Zac", "Zane",
	],
	"female": [
		"Abby", "Ada", "Adele", "Aisha", "Alana", "Alex", "Alice", "Alma", "Amara", "Amber", "Amina", "Amy", "Ana", "Andrea", "Angela", "Anh", "Anika",
		"Anita", "Anna", "Annie", "Asha", "Audrey", "Ava", "Barb", "Beatriz", "Bec", "Belinda", "Bella", "Beryl", "Beth", "Bev", "Bianca", "Birgit", "Bonnie",
		"Brenda", "Briony", "Bronwyn", "Camila", "Cara", "Carla", "Carmel", "Carol", "Cass", "Cath", "Celia", "Chloe", "Chris", "Claire", "Clara", "Colleen",
		"Connie", "Coral", "Daisy", "Dana", "Daphne", "Dawn", "Deb", "Deepa", "Denise", "Di", "Diana", "Divya", "Donna", "Doreen", "Edie", "Effie", "Elaine",
		"Elena", "Elise", "Ella", "Ellen", "Elsie", "Emma", "Erin", "Esme", "Esther", "Eve", "Farah", "Fatima", "Faye", "Fiona", "Fleur", "Flo", "Fran",
		"Freya", "Gail", "Gemma", "Georgia", "Gina", "Ginny", "Grace", "Greta", "Gwen", "Hana", "Hannah", "Harriet", "Hazel", "Heather", "Heidi", "Helen",
		"Holly", "Huong", "Ida", "Imogen", "Indira", "Ines", "Ingrid", "Irene", "Iris", "Isla", "Ivy", "Jacinta", "Jade", "Jan", "Jane", "Janelle", "Jas",
		"Jean", "Jenny", "Jess", "Jill", "Joan", "Jodie", "Josie", "Joy", "Joyce", "Judy", "Julie", "June", "Kaitlyn", "Karen", "Kate", "Kavita", "Kay",
		"Keira", "Kelly", "Kerry", "Kim", "Kirsty", "Kylie", "Lara", "Laura", "Layla", "Leah", "Leanne", "Leila", "Lena", "Libby", "Lily", "Lin", "Linda",
		"Lisa", "Liv", "Liz", "Lola", "Lou", "Lucy", "Lyn", "Mabel", "Maeve", "Maggie", "Mai", "Mandy", "Marg", "Maria", "Marika", "Marnie", "Mary", "Maya",
		"Meg", "Mei", "Mel", "Mia", "Mila", "Mira", "Moira", "Molly", "Mona", "Nadia", "Nancy", "Naomi", "Narelle", "Nat", "Nell", "Nerida", "Nga", "Nicole",
		"Nina", "Noor", "Nora", "Olga", "Olive", "Olivia", "Padma", "Pam", "Pat", "Patsy", "Paula", "Pearl", "Penny", "Petra", "Phoebe", "Pia", "Pip",
		"Priya", "Rachel", "Ramona", "Renee", "Reva", "Rhonda", "Rita", "Robyn", "Ros", "Rosa", "Rosie", "Roz", "Ruby", "Ruth", "Sally", "Sandra", "Sana",
		"Sarah", "Shaz", "Sheila", "Shirley", "Sita", "Skye", "Sofia", "Sonia", "Steph", "Sue", "Susie", "Sylvia", "Talia", "Tamara", "Tanya", "Tara", "Tash",
		"Tess", "Thea", "Thi", "Tina", "Toni", "Tracey", "Trish", "Uma", "Val", "Vera", "Vicki", "Viv", "Wanda", "Wendy", "Winnie", "Yasmin", "Yoko",
		"Yvonne", "Zahra", "Zara", "Zoe",
	],
}
const LAST := [
	"Adams", "Ahmed", "Aitken", "Ali", "Allen", "Amos", "Anders", "Andrews", "Archer", "Arnold", "Atkins", "Bailey", "Baker", "Bala", "Banks", "Barker",
	"Barlow", "Barrett", "Barton", "Bates", "Baxter", "Beck", "Bell", "Bennett", "Berg", "Bianchi", "Bird", "Blair", "Bolton", "Booth",
	"Boyd", "Bradley", "Brennan", "Briggs", "Brooks", "Brown", "Bruno", "Burgess", "Burke", "Burns", "Butler", "Byrne", "Cameron", "Carey", "Carr",
	"Carter", "Casey", "Chan", "Chandra", "Chang", "Chapman", "Chen", "Clarke", "Cole", "Collins", "Conti", "Cook", "Cooper", "Costa", "Craig",
	"Crane", "Cross", "Cullen", "Curtis", "Dalton", "Daly", "Das", "Davey", "Davis", "Dawson", "Day", "Dean", "Desai", "Diaz", "Dixon", "Dobson", "Dolan",
	"Doyle", "Drew", "Duffy", "Duggan", "Dunn", "Dwyer", "Eaton", "Edwards", "Egan", "Ellis", "Emery", "Evans", "Farrell", "Faulkner", "Fenton",
	"Fischer", "Fisher", "Fleming", "Fletcher", "Flynn", "Foley", "Forbes", "Ford", "Foster", "Fox", "Fraser", "French", "Fry", "Fuller",
	"Galea", "Gallo", "Garcia", "Gibbs", "Gibson", "Gill", "Glover", "Gomez", "Goodwin", "Gordon", "Graham", "Grant", "Gray", "Green", "Greco", "Griffin",
	"Gupta", "Hale", "Hall", "Halloran", "Hamid", "Hansen", "Harding", "Harris", "Hart", "Hartley", "Hayes", "Healy", "Heath", "Henry", "Hewitt", "Hill",
	"Hobbs", "Hodge", "Holmes", "Hooper", "Hope", "Horvat", "Huang", "Hughes", "Hussain", "Huynh", "Ito", "Iyer", "Jackson",
	"James", "Jansen", "Jarvis", "Jensen", "Johns", "Jones", "Joseph", "Joshi", "Joyce", "Kane", "Kapoor", "Kaur", "Kay", "Keane", "Keller", "Kelly",
	"Kemp", "Kennedy", "Kerr", "Khan", "King", "Kirby", "Klein", "Knight", "Knox", "Kovac", "Kowalski", "Kumar", "Lacey", "Lam", "Lambert", "Lane",
	"Larsen", "Lawson", "Le", "Leach", "Lee", "Lewis", "Li", "Lim", "Little", "Liu", "Lloyd", "Lopez", "Love", "Lowe", "Lucas", "Lynch", "Mackay",
	"Maher", "Mahoney", "Malik", "Manning", "Marino", "Marks", "Marsh", "Martin", "Mason", "Mehta", "Mendis", "Meyer", "Miles", "Miller", "Mills",
	"Milne", "Moore", "Moran", "Morgan", "Morris", "Moss", "Muller", "Murphy", "Murray", "Nair", "Nash", "Nelson", "Newman", "Ng", "Nguyen", "Nicholls",
	"Nolan", "Norris", "Novak", "O'Brien", "O'Dea", "O'Neill", "Oliver", "Olsen", "Ortiz", "Osborne", "Owens", "Page", "Papas", "Park", "Parker",
	"Parsons", "Patel", "Pavlou", "Pearce", "Perera", "Perry", "Peters", "Petrov", "Pham", "Phan", "Phillips", "Pike", "Poole", "Porter",
	"Powell", "Price", "Pritchard", "Quinn", "Rahman", "Ramos", "Rao", "Reddy", "Reed", "Reid", "Reilly", "Reyes", "Rice", "Richards", "Riley", "Rizzo",
	"Roberts", "Robson", "Romano", "Rose", "Ross", "Rossi", "Rowe", "Russo", "Ryan", "Salter", "Sanders", "Santos", "Sato", "Saunders", "Savage", "Scott",
	"Shah", "Sharma", "Sharpe", "Shaw", "Shields", "Short", "Sims", "Singh", "Slater", "Sloan", "Smith", "Snow", "Sousa", "Spencer", "Stanley", "Steele",
	"Stokes", "Stubbs", "Suzuki", "Swan", "Sweeney", "Tait", "Tan", "Tanner", "Tate", "Taylor", "Teague", "Thomas", "Tran", "Tranter",
	"Tucker", "Tully", "Turner", "Tyler", "Vella", "Vince", "Vu", "Wade", "Walker", "Wall", "Walsh", "Wang", "Ward", "Watts", "Weaver", "Webb",
	"Webster", "Weir", "Wells", "West", "Wheeler", "White", "Wilcox", "Wilson", "Winter", "Wong", "Wood", "Woods", "Wright", "Wu", "Yang", "Yates",
	"Yilmaz", "Young", "Zammit", "Zhang",
]

# Pairs that are rude said aloud, or someone well known. Anyone who'd have one picks again.
const NEVER := [
	"Wayne King", "Wayne Kerr", "Di Young", "Rosie West", "Norm Bates", "Rob Banks", "Holly Wood", "Diana Spencer", "Helen Keller",
	"Travis Scott", "Tony Bennett", "Mel Brooks", "Kelly Slater", "Wayne Swan", "Fred West", "Eric Harris", "Jim Jones", "Mark Chapman",
	"Aaron Carter", "Adam Scott", "Adam West", "Alan Jones", "Alice Cooper", "Amy Adams", "Andy Murray", "Angus Young", "Barry Hall", "Barry White", "Bernie Sanders", "Bonnie Tyler", "Brenda Lee", "Brett Lee", "Bruce Lee",
	"Cam Smith", "Carol King", "Chris Brown", "Chris Evans", "Chris Martin", "Clive James", "Colin Farrell", "Colin Powell", "Dave Hughes", "Dawn Fraser", "Dawn French", "Dean Jones", "Dean Martin", "Diana Ross", "Dylan Thomas",
	"Ed Harris", "Eddie Murphy", "Eli Manning", "Errol Flynn", "Gary Barlow", "Gary Cooper", "Grace Jones", "Grace Kelly", "Graeme Kennedy", "Guy Pearce", "Harry Kane", "Helen Clarke", "Helen Reddy", "Henry Ford", "Henry Lawson", "Hugh Grant",
	"Ian Curtis", "Ian Fleming", "Ian Smith", "Imran Khan", "Jack White", "Jason Day", "Jim Carey", "Joan Collins", "Jodie Foster", "Judy Davis", "Julie Andrews", "Julie Goodwin", "Kate Fischer", "Kate Miller", "Kate Moss", "Keith Richards", "Kerry O'Brien",
	"Les Murray", "Lou Reed", "Lucy Liu", "Luke Perry", "Maggie Smith", "Mal Fraser", "Mal Young", "Mandy Moore", "Mark Taylor", "Max Walker", "Meg Ryan", "Mel Gibson", "Merv Hughes", "Mick Taylor", "Naomi Watts", "Neil Young", "Nick Carter", "Nora Jones",
	"Owen Wilson", "Paul Kelly", "Paul Newman", "Paul Walker", "Paul Young", "Penny Wong", "Pete Evans", "Pete Murray", "Phil Collins", "Phil Hughes", "Ricky Martin", "Rob Lowe", "Roger Moore", "Roger Taylor", "Rosa Park", "Ruby Rose", "Ryan Adams",
	"Sam Kerr", "Sam Smith", "Stan Grant", "Stan Lee", "Steve Martin", "Steve Smith", "Ted Kennedy", "Ted Turner", "Tim Allen", "Tim Cook", "Tina Turner", "Tom Baker", "Tom Ford", "Tom Jones", "Tony Blair", "Tony Martin", "Warwick Davis", "Wayne Carey",
	"Will Farrell", "Will Smith", "Will Young",
]


static func made(id: int, gender: String) -> String:
	var luck := RandomNumberGenerator.new()
	luck.seed = id + 7000003
	var firsts: Array = FIRST.get(gender, FIRST.male)
	var name := ""
	while name == "" or name in NEVER:
		name = "%s %s" % [firsts[luck.randi() % firsts.size()], LAST[luck.randi() % LAST.size()]]
	return name


static func first_of(name: String) -> String:
	return name.get_slice(" ", 0)


# This name if nobody taken has it, or else the same first name with another last one. taken is {name: true}. Only with every
# last name used does it come to a number.
static func unused(wanted: String, id: int, taken: Dictionary) -> String:
	if not taken.has(wanted):
		return wanted
	var first := first_of(wanted)
	for i in LAST.size():
		var name := "%s %s" % [first, LAST[posmod(id + i, LAST.size())]]
		if not taken.has(name) and not name in NEVER:
			return name
	var many := 2
	while taken.has("%s %d" % [wanted, many]):
		many += 1
	return "%s %d" % [wanted, many]
