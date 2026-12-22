class_name Names
extends RefCounted

# What strangers are called: a first name and a last one, worked out from their number, so every PC agrees. Whoever we've met
# has theirs kept (Known), so these lists can grow or change and nobody we know is renamed. Nobody has the name of anyone
# with a shop in town, or a last name that would give us someone famous (no Potter, for Harry), and there's nothing the
# pixel letters can't draw.

const FIRST := {
	"male": [
		"Aaron", "Abdul", "Adam", "Aidan", "Ajay", "Alan", "Aleks", "Allan", "Amir", "Andy", "Angus", "Anil", "Anton", "Archie", "Arjun", "Arthur", "Barry",
		"Ben", "Bernie", "Bilal", "Blake", "Bogdan", "Brad", "Brendan", "Brett", "Bruce", "Bruno", "Callum", "Cam", "Carlo", "Cedric", "Chen", "Chris",
		"Clancy", "Clive", "Colin", "Craig", "Curtis", "Dale", "Damo", "Danny", "Darcy", "Darren", "Dave", "Dean", "Declan", "Dennis", "Deepak", "Des",
		"Dimitri", "Dinesh", "Doug", "Duncan", "Dylan", "Ed", "Eddie", "Eli", "Emil", "Enzo", "Eric", "Errol", "Ethan", "Ewan", "Farid", "Felix", "Finn",
		"Francis", "Frank", "Fred", "Gary", "Gavin", "Gaz", "Gino", "Glen", "Goran", "Graeme", "Grant", "Greg", "Guido", "Guy", "Hamish", "Harry", "Harvey",
		"Hassan", "Henry", "Hugh", "Hung", "Hugo", "Ian", "Imran", "Ivan", "Jack", "Jai", "Jake", "Jamal", "Jarrod", "Jason", "Jeff", "Jerome", "Jim", "Joe",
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
	"Barlow", "Barrett", "Barton", "Bates", "Baxter", "Beck", "Bell", "Bennett", "Berg", "Bianchi", "Bird", "Bishop", "Blair", "Bolton", "Booth",
	"Boyd", "Bradley", "Brennan", "Briggs", "Brooks", "Brown", "Bruno", "Burgess", "Burke", "Burns", "Butler", "Byrne", "Cameron", "Carey", "Carr",
	"Carter", "Casey", "Chan", "Chandra", "Chang", "Chapman", "Chen", "Clarke", "Cole", "Collins", "Conti", "Cook", "Cooper", "Costa", "Cox", "Craig",
	"Crane", "Cross", "Cullen", "Curtis", "Dalton", "Daly", "Das", "Davey", "Davis", "Dawson", "Day", "Dean", "Desai", "Diaz", "Dixon", "Dobson", "Dolan",
	"Doyle", "Drew", "Duffy", "Duggan", "Dunn", "Dutton", "Dwyer", "Eaton", "Edwards", "Egan", "Ellis", "Emery", "Evans", "Farrell", "Faulkner", "Fenton",
	"Ferrari", "Fischer", "Fisher", "Fleming", "Fletcher", "Flynn", "Foley", "Forbes", "Ford", "Foster", "Fox", "Fraser", "French", "Fry", "Fuller",
	"Galea", "Gallo", "Garcia", "Gibbs", "Gibson", "Gill", "Glover", "Gomez", "Goodwin", "Gordon", "Graham", "Grant", "Gray", "Green", "Greco", "Griffin",
	"Gupta", "Hale", "Hall", "Halloran", "Hamid", "Hansen", "Harding", "Harris", "Hart", "Hartley", "Hayes", "Healy", "Heath", "Henry", "Hewitt", "Hill",
	"Ho", "Hobbs", "Hodge", "Holmes", "Hooper", "Hope", "Horvat", "Huang", "Hughes", "Hunt", "Hussain", "Huynh", "Ito", "Iyer", "Jackson",
	"James", "Jansen", "Jarvis", "Jensen", "Johns", "Jones", "Joseph", "Joshi", "Joyce", "Kane", "Kapoor", "Kaur", "Kay", "Keane", "Keller", "Kelly",
	"Kemp", "Kennedy", "Kerr", "Khan", "King", "Kirby", "Klein", "Knight", "Knox", "Kovac", "Kowalski", "Kumar", "Lacey", "Lam", "Lambert", "Lane",
	"Larsen", "Lawson", "Le", "Leach", "Lee", "Lewis", "Li", "Lim", "Little", "Liu", "Lloyd", "Long", "Lopez", "Love", "Lowe", "Lucas", "Lynch", "Mackay",
	"Maher", "Mahoney", "Malik", "Manning", "Marino", "Marks", "Marsh", "Martin", "Mason", "Mehta", "Mendis", "Meyer", "Miles", "Miller", "Mills",
	"Milne", "Moore", "Moran", "Morgan", "Morris", "Moss", "Muller", "Murphy", "Murray", "Nair", "Nash", "Nelson", "Newman", "Ng", "Nguyen", "Nicholls",
	"Nolan", "Norris", "Novak", "O'Brien", "O'Dea", "O'Neill", "Oliver", "Olsen", "Ortiz", "Osborne", "Owens", "Page", "Papas", "Park", "Parker",
	"Parsons", "Patel", "Pavlou", "Pearce", "Perera", "Perry", "Peters", "Petrov", "Pham", "Phan", "Phillips", "Pike", "Poole", "Porter",
	"Powell", "Price", "Pritchard", "Quinn", "Rahman", "Ramos", "Rao", "Reddy", "Reed", "Reid", "Reilly", "Reyes", "Rice", "Richards", "Riley", "Rizzo",
	"Roberts", "Robson", "Romano", "Rose", "Ross", "Rossi", "Rowe", "Russo", "Ryan", "Salter", "Sanders", "Santos", "Sato", "Saunders", "Savage", "Scott",
	"Shah", "Sharma", "Sharpe", "Shaw", "Shields", "Short", "Sims", "Singh", "Slater", "Sloan", "Smith", "Snow", "Sousa", "Spencer", "Stanley", "Steele",
	"Stokes", "Stubbs", "Suzuki", "Swan", "Sweeney", "Tait", "Tan", "Tanner", "Tate", "Taylor", "Teague", "Thomas", "Thorpe", "Tran", "Tranter",
	"Tucker", "Tully", "Turner", "Tyler", "Vella", "Vince", "Vu", "Wade", "Walker", "Wall", "Walsh", "Wang", "Ward", "Watts", "Weaver", "Webb",
	"Webster", "Weir", "Wells", "West", "Wheeler", "White", "Wilcox", "Wilson", "Winter", "Wong", "Wood", "Woods", "Wright", "Wu", "Yang", "Yates",
	"Yilmaz", "Young", "Zammit", "Zhang",
]


static func made(id: int, gender: String) -> String:
	var luck := RandomNumberGenerator.new()
	luck.seed = id + 7000003
	var firsts: Array = FIRST.get(gender, FIRST.male)
	return "%s %s" % [firsts[luck.randi() % firsts.size()], LAST[luck.randi() % LAST.size()]]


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
		if not taken.has(name):
			return name
	var many := 2
	while taken.has("%s %d" % [wanted, many]):
		many += 1
	return "%s %d" % [wanted, many]
