extends RefCounted
const J := {
	"coelho": ["Lebre-americana", "Lepus americanus", "No inverno fica branca. Só foge quando você chega perto: venha de cima, em mergulho."],
	"rato": ["Rato-do-prado", "Microtus pennsylvanicus", "Minúsculo. Suas trilhas brilham em ultravioleta na visão de águia."],
	"truta": ["Truta-arco-íris", "Oncorhynchus mykiss", "Sobe à superfície para comer insetos: é aí que você ataca."],
	"salmao": ["Salmão-prateado", "Oncorhynchus kisutch", "A base da dieta das águias desta ilha."],
	"salmaorei": ["Salmão-rei", "Oncorhynchus tshawytscha", "Pesa mais que você! Se agarrar um, talvez precise nadar até a margem."],
	"gaivota": ["Gaivota-do-pacífico", "Larus glaucescens", "Segue barcos de pesca. Quando circula alto, aponta uma térmica."],
	"corvo": ["Corvo-comum", "Corvus corax", "Anda em bando e adora provocar águias. Grite para espantar."],
	"pato": ["Pato-real", "Anas platyrhynchos", "O macho tem a cabeça verde. Decola direto da água."],
	"pescadora": ["Águia-pescadora", "Pandion haliaetus", "Pesca melhor que você. Mas o peixe dela pode ser seu."],
	"cervo": ["Cervo-de-cauda-preta", "Odocoileus hemionus", "Grande demais para caçar. Os machos trocam a galhada todo ano."],
	"urso": ["Urso-pardo", "Ursus arctos", "Passa o dia no rio atrás de salmão."],
	"orca": ["Orca", "Orcinus orca", "A família patrulha a costa oeste. Procure os jatos de vapor no mar."],
	"pescador": ["Pescador", "Homo sapiens", "Passa a manhã inteira no cais. Pega menos peixe que você."],
	"observador": ["Observador de aves", "Homo sapiens", "Está olhando para você de binóculo. Enxerga 8 vezes pior."],
	"morador": ["Morador da vila", "Homo sapiens", "Gente tranquila. Os telhados deles são ótimos poleiros."],
	"filhote": ["Seus filhotes", "Haliaeetus leucocephalus", "Nascem cinza. A cabeça branca só vem com uns 5 anos."],
	"farol": ["Farol do Cabo", "Construído em 1911", "O ponto mais alto do litoral oeste. Vento garantido."],
	"vila": ["Vila da Baía", "43 moradores", "Casas de madeira, varais e cheiro de peixe."],
	"cais": ["Cais", "Vila da Baía", "Aqui os salmões passam em cardume."],
	"cabana": ["Cabana do Lago", "Madeira de abeto", "Sempre tem fumaça na chaminé."],
	"acampamento": ["Acampamento", "Trilha do vale", "Uma barraca laranja e uma fogueira."],
	"torre": ["Torre de Rádio", "50 metros", "O melhor poleiro artificial da ilha."],
	"pico": ["Pico da Coroa", "957 metros", "Daqui se vê a ilha inteira."],
	"ponte": ["Ponte do Rio", "Trilha da vila", "Os salmões descansam na sombra dela."],
	"naufragio": ["Naufrágio", "Escuna, 1887", "Só sobraram as costelas do casco."],
	"cachoeira": ["Cachoeira do Véu", "54 metros", "O lago despenca direto no vale."],
	"ninho": ["Seu ninho", "Quase 1 tonelada", "Casais de águias reformam o mesmo ninho por décadas."]}
const ORDER := ["filhote", "coelho", "rato", "truta", "salmao", "salmaorei", "pato", "gaivota", "corvo", "pescadora", "cervo", "urso", "orca", "pescador", "observador", "morador", "ninho", "cachoeira", "cabana", "acampamento", "ponte", "vila", "cais", "naufragio", "farol", "torre", "pico"]
const Q := [["olhar", "Segure o botão direito e olhe em volta com a visão de águia"], ["decolar", "Aperte Espaço para decolar"], ["mergulho", "Ganhe altura e segure Shift para mergulhar a mais de 120 km/h"], ["pousar", "Mire num poleiro e aperte E para pousar"], ["peixe", "Pesque: voe rente à água segurando o botão esquerdo"], ["ninho", "Leve o peixe para os filhotes no ninho"], ["grito", "Solte o grito com Q (segure para o grito longo)"], ["termica", "Suba 150 m numa térmica sem bater asas"], ["coelho", "Pegue uma lebre em mergulho"], ["farol", "Pouse no topo do Farol do Cabo"], ["roubo", "Roube o peixe da águia-pescadora: persiga até ela soltar"], ["pico", "Pouse no Pico da Coroa, a 957 metros"], ["diario", "Complete 20 descobertas no diário"], ["voaram", "Crie os filhotes até eles voarem"]]
const PERK := [["Visão", "Zoom mais forte e presas brilham de mais longe"], ["Garras", "Alcance maior e carrega mais peso"], ["Asas", "Mais força, menos arrasto"], ["Fôlego", "Cansa mais devagar"]]
const STAGE := [2.5, 6.0, 11.0, 18.0]
