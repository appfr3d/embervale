extends RefCounted

# Costs are timber, stone, gold, food. Speeds are cells per second.
const ROLES={
	"Steward":{"art":8,"hp":48,"damage":3,"reach":1.5,"delay":25,"speed":2.35,"sight":5,"cost":[0,0,0,30],"from":"Hall","time":140},
	"Explorer":{"art":68,"hp":56,"damage":4,"reach":1.5,"delay":18,"speed":4.2,"sight":10,"cost":[0,0,0,15],"from":"Hall","time":80},
	"Warden":{"art":69,"hp":205,"damage":12,"reach":1.55,"delay":22,"speed":1.8,"sight":6,"cost":[0,0,10,70],"from":"Barracks","time":175},
	"Guard":{"art":69,"hp":115,"damage":15,"reach":1.55,"delay":17,"speed":2.55,"sight":6,"cost":[0,0,5,35],"from":"Barracks","time":105},
	"Thornbow":{"art":70,"hp":48,"damage":10,"reach":5.5,"delay":23,"speed":2.6,"sight":7,"cost":[20,0,0,35],"from":"Range","time":125},
	"Archer":{"art":70,"hp":58,"damage":12,"reach":5.5,"delay":23,"speed":2.75,"sight":7,"cost":[15,0,0,30],"from":"Range","time":115},
	"Windrider":{"art":71,"hp":105,"damage":17,"reach":1.6,"delay":18,"speed":4.4,"sight":7,"cost":[0,0,20,55],"from":"Stable","time":140},
	"Rider":{"art":71,"hp":145,"damage":21,"reach":1.6,"delay":18,"speed":3.8,"sight":7,"cost":[0,0,20,55],"from":"Stable","time":130},
	"Ram":{"art":76,"hp":210,"damage":6,"reach":1.6,"delay":28,"speed":1.9,"sight":5,"cost":[35,0,20,30],"from":"Forge","time":150}
}
# In large games and online, heraldry belongs to a seat, independent of realm.
const LIVERY=["5db5ff","ff6156","d697ff","60e392","ffce4d"]
const COLORS=["Blue","Red","Violet","Green","Gold"]
const REALMS=[
	{"name":"Slate Concord","color":"5daaff","bonus":"+30% Hall and guard HP  •  +20% defense HP","fort":1.2,"strike":1.0,"armor":1.3,"timber":9,"horse":1.0,"bow":1.0,"sight":0},
	{"name":"Rowan Kin","color":"6adc92","bonus":"Faster logging  •  +1 sight  •  +20% bow damage","fort":1.0,"strike":1.0,"armor":1.0,"timber":6,"horse":1.0,"bow":1.2,"sight":1},
	{"name":"Saffron Host","color":"ffbb56","bonus":"+25% scout and rider speed  •  +15% rider damage","fort":1.0,"strike":1.15,"armor":1.0,"timber":9,"horse":1.25,"bow":1.0,"sight":0}
]
# Each upgrade costs its base price times the current building level.
const HALL_UPGRADE=[60,40,25]
const SITE_UPGRADE=[25,15,10]
const WALL_UPGRADE=[15,10,5]
const BUILDINGS={
	"Bridge":{"timber":12,"sprite":11,"beds":0,"hp":180},
	"Wall":{"timber":7,"sprite":11,"beds":0,"hp":220},
	"Cottage":{"site":80,"timber":50,"sprite":25,"beds":4,"hp":190},
	"Farm":{"site":81,"timber":40,"sprite":28,"beds":0,"hp":165,"output":3,"base":10,"gain":5},
	"Gold Mine":{"site":86,"hall":3,"timber":90,"stone":35,"sprite":89,"beds":0,"hp":230,"output":2,"base":4,"gain":2},
	"Stone Quarry":{"site":82,"hall":3,"timber":85,"sprite":91,"beds":0,"hp":220,"output":1,"base":6,"gain":3},
	"Sawmill":{"site":80,"hall":3,"timber":75,"stone":25,"sprite":90,"beds":0,"hp":205,"output":0,"base":8,"gain":4},
	"Barracks":{"site":82,"timber":60,"sprite":64,"beds":0,"hp":265,"train":"Guard"},
	"Range":{"site":83,"timber":60,"sprite":65,"beds":0,"hp":225,"train":"Archer"},
	"Watchtower":{"site":84,"timber":50,"stone":25,"sprite":66,"beds":0,"hp":235},
	"Stable":{"site":85,"hall":2,"timber":80,"stone":10,"sprite":67,"beds":0,"hp":245,"train":"Rider"},
	"Gate":{"timber":28,"sprite":87,"site":88,"beds":0,"hp":290},
	"Forge":{"site":86,"hall":2,"timber":90,"stone":25,"sprite":77,"beds":0,"hp":260,"train":"Ram"}
}
