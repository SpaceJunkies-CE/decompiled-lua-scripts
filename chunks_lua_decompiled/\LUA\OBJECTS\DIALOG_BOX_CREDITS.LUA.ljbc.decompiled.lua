local _CScript = ffi.C
local _Vec2D_ctor = ffi.typeof("struct _Vec2D")
local _Vec4D_ctor = ffi.typeof("struct _Vec4D")
local Vector2 = _Vec2D_ctor
local Vector4 = _Vec4D_ctor
local _Matrix44_ctor = ffi.typeof("struct _Matrix44")

local function Matrix(i, j, k, t)
	if i == nil and j == nil and k == nil and t == nil then
		return _Matrix44_ctor(1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
	else
		return _Matrix44_ctor(i.x, i.y, i.z, i.w, j.x, j.y, j.z, j.w, k.x, k.y, k.z, k.w, t.x, t.y, t.z, t.w)
	end
end

local _FFI_ListInt = ffi.typeof("int[?]")
local _FFI_ListFloat = ffi.typeof("float[?]")
local _FFI_ListVector4 = ffi.typeof("struct _Vec4D[?]")
local _FFI_ListMatrix44 = ffi.typeof("struct _Matrix44[?]")
local _FFI_ListMatrix44Ptr = ffi.typeof("struct _Matrix44*[?]")
local _QueryDesc_ctor = ffi.typeof("struct _QueryDesc")

local function QueryDesc()
	local result = _QueryDesc_ctor()
	result.MaxResultsCount = 1
	result.IncludeColFlags = -1

	return result
end

local _FFILocalFuncs = _FFIFuncs
local _EngineFuncs = _GlobalEngineFuncs

local function math_round(_v, _decimal)
	local mult = math.pow(10, _decimal or 0)

	return math.floor(_v * mult + 0.5) / mult
end

local function math_frac(_v)
	local i, f = math.modf(_v)

	return f
end

local function Vector4_AsPosition(v)
	return Vector4(v.x, v.y, v.z, 1)
end

local function Vector4_AsDirection(v)
	return Vector4(v.x, v.y, v.z, 0)
end

local function math_quat_from_axis_angle(rot_axis, angle)
	local sqr_norm = rot_axis:SqrNorm()

	if sqr_norm < 0.0001 or angle < 0.0001 then
		return Vector4(0, 0, 0, 1)
	end

	if math.abs(sqr_norm - 1) > 0.001 then
		rot_axis = rot_axis:Normalize()
	end

	local half_angle = angle * 0.5
	local v = rot_axis * math.sin(half_angle)
	local w = math.cos(half_angle)

	return Vector4(v.x, v.y, v.z, w)
end

return {
	{
		Class = "TypeImage",
		Scale = 0.5,
		Pow22 = true,
		Image = Credits_LogoFinal
	},
	{
		Class = "TypeImage",
		Pow22 = true,
		Image = Credits_Brigit
	},
	" \n##S110PROJECT DIRECTORS##SS \n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Adrian Lacey
Sebastien Morin
Romain Vazeille
Philippe Vimont

##S110ENGINE##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Mathieu Albert
Benjamin Bonnet
Benjamin Couratin
David Fournier
Vincent Lhullier
Samuele Panzeri
Yoann Perrier
Jean-Emmanuel Rumeau
Philippe Vimont

##S110GAMEPLAY PROGRAMMING##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Sylvain Casanas
Joel Engalenc
Morgan Maignant
Sebastien Morin

##S110ONLINE##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Benjamin Bonnet
Alexandre Pelletier
Nicolas Raby
Gabriel Rassoul
Johnny Vongprasith

##S110TECHNICAL ART##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Kasper Ghyllebert
Jean-Pierre Johannes
Benjamin Mouret
Romain Pommier

##S110ART##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Frank Quercioli
Pascal Ackermann
Loïc Anquetil
Yannick Bachelart
Adrien Cortes
Jean-Pierre Johannes
David Legrand
Anthony Simon

##S110DESIGN##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Remi Boutin
Hakim Idjouadiene
Sebastien Morin
Christophe Pic
Christophe Remy

##S110AUDIO##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Charlie Atanasyan
Benjamin Nachman
Corentin Jouet

##S110ASSOCIATE PRODUCERS##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Mary Arteta
Loic Brioude

##S110DEV TEST##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Fabien Paesani
Cédric Atzori
Ludovic Esperou
Clément Gamero
Lucie Garcia
Gary Gombaud-Saintonge
Guillaume Gouin
Callaghan McCarthy
Thomas Volpi

##S110MARKETING & COMMUNITY##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Mary Arteta
Guillaume Cerda
Charlotte Dubois
Kevin Erwin
Florent Jeannot
Alexis Lamarche

##S110MARKETING ARTISTS##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Daurélia Gazel
Martin Portais

##S110LOCALIZATION##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Gérard Barnaud


##S110VERY SPECIAL THANKS##SS
To Serge Hascoet,
Merci and thank you
for letting us play with the future!

##S110SPECIAL THANKS##SS
Jean-Christophe Alessandri
Guillaume Arvieu
Olivier Desanges
Sebastien du Jeu
Charlie Faucheux
Julien Lafont
Benoit Maury-Bouet
Nico Normandon
Benjamin "Benga" Mouret
Jean-Yves Regnault
Walter Vasse
Morgan Yon

##S110PRODUCTION BABIES##SS
Adrien Casanas
Lou Cerda
Lili Cortes





##S110ENGLISH VO ACTORS##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Todd Boyce
Kerry Shale

##S110MUSIC##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Feel for music
Additional track by Tom Salta: Recover
Music composed by Feel for Music

##S110ADDITIONAL TRACKS BY##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
ARTIST OF THE YEAR
Petri Alanko
Tom Salta
Joseph Trapanese

##S110FRENCH TRANSLATION##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Xavier Vibert

##S110FRENCH VOICES##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Grégory Nardella
Morgan Gastanaga

##S110GERMAN TRANSLATION##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Dieter Pfeil
Stefan Dinger

##S110GERMAN AUDIO PRODUCTION##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Tonstudio Krauthausen GmbH

##S110GERMAN VOICES##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Volker Wolf
Julian Horeyseck

##S110SPANISH TRANSLATION##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
UISCE MASSMEDIA
Esperanza Hernandez

##S110SPANISH AUDIO PRODUCTION##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Jesús Lázaro

##S110SPANISH VOICES##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Luis Bajo

##S110JAPANESE TRANSLATION##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
UBISOFT KK JAPAN
Shunsuke Saiki

##S110JAPANESE VOICES##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Manabu Sakamaki
Taira Kikumoto

##S110CHINESE TRANSLATION##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
UBISOFT LIMITED HONG KONG
Rivet Chiu
Play4Fun Co., Ltd.
Chava Chou
Kinga Wang
Shin-Yi Lin

##S110CHINESE VOICES##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Zhang Lei 
Liu Gang
Seraphin Fang
Masaru Hu

##S110KOREAN TRANSLATION##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
UBISOFT KOREA
Wade Lim

##S110KOREAN VOICES##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Jung Hwan, So
Kyung Sun, Shin




##S110MONTPELLIER USER RESEARCH LAB##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Adriano Losito
Alex Pastor
Justine Jung
Loriane Savona

##S110RED STORM USER RESEARCH LAB##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Scott Shirhall
Jared Cary
Jesse Ruderman
Geoffrey Goff




- GNS TEAMS -
 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nGNS GLOBAL OPERATIONS DIRECTOR\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Eric Sasseville

IT ASSOCIATE DIRECTOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Jon Mechan

PROJECT & ACCOUNT MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Zhang Yu (FisH)

ONLINE IT MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Dorian Basuyau

GNS ONLINE STANDARD GAMES
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Zhao Yue (Lydia)
Zhang Yun (Nicole)
Stan Wong
Stephane Olivier
Abdul Hannan Choksi
Zhang Xiao Guang
Zhang Hui (Alex)

CLIENT MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Matthieu Cote




- WW QUALITY CONTROL -
 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nWW QUALITY CONTROL DIRECTOR\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Pierre Jouen

WW QUALITY CONTROL MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Ioan Turcanu
Navid Shaikh
Pierre-Luc Neron
Mircea Nutu

PUNE QC DIRECTOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Abhijeet Bajaj

PUNE QC OPERATIONS MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Rahul Khatal

PUNE QC TECHNICAL UNIT MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Amol More

PUNE COMPLIANCE TEAM LEAD
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Vipin Trisal

PUNE COMPLIANCE ASS TEAM LEAD
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Tomal Banerjee

COMPLIANCE PROJECT LEAD
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Shahezad Syed

COMPLIANCE SPECIALIST
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Ashish Ingale
Chirag Rathod
Divyanshu Goswami
Gaurav Sorot
Neha Ekal
Nitin Katekhaye
Priyanka Hawaldar
Avadhut Mulay
Sneha Kumari

PUNE UOR/NETWORKING TEAM LEAD
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Deepak Kumar

PUNE UOR/NETWORKING PROJECT LEAD
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Swapnil Bapat

PUNE UOR/NETWORKING SPECIALISTS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Abdulrahim Ansari
Ajinkya Joshi
Priyanka Thombre
Saurabh Valunjkar
Vikas Gavade
Yogesh Vibhute

PUNE UX REQUIREMENTS TEAM LEAD
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Vinit Shetty

PUNE UX REQUIREMENTS SPECIALISTS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Abhilash Narayana
Rahul Sasidharan
Gaurav Bhave

LIVEQA BUCHAREST
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Razvan Medintu
Rahul Sasidharan
Alexandru Cezar Radu
Adrian Benedic
Cristina Siclovan
Alexandru-Stelian Rotaru
Andreea Rosca
Preda-Harold Sava
Raluca-Ana-Maria Constantinof
Roxana Milea
Silviu-Alexandru Briceag
Cristian Serbanoiu
Radu-Pavel Moga
Mihail-Marcel Marin
Radu-Pavel Moga
Cornel-Sorin Aprodu
Catalin-Andrei Snihur
Andreas-Mihai Ternovetchi
Alexandru-Cristian Ciuperca




- QA BY TESTRONIC -
 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nQA DIRECTOR\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Erik Hittenhausen

QA MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Adam Biwojno

QA PROJECT MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Elżbieta Pustuł

QA PROJECT LEAD
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Dawid Turbaczewski

FUNCTIONALITY QA TECHNICIANS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Agata Cywińska
Jacek Skolimowski
Jacek Stolarczyk
Krzysztof Daszkowski
Lingeshwaran Krishnan
Łukasz Nowobilski
Michał Chocian
Michał Pawliński
Piotr Doan
Piotr Ptaszyński
Ryszard Bartocha





##S110FRANCE STUDIOS DIRECTION##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Olivier De Rotalier
Benoit Godinot
Xavier Poix

##S110MONTPELLIER STUDIO DIRECTION##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Guillaume Carmona
Francis Coldeboeuf

##S110MONTPELLIER STUDIO OPERATIONS##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Bruno Galet

##S110MONTPELLIER FINANCIAL PLANNING##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Antoine Merveille
Sinclair Romagnoli

##S110MONTPELLIER HR & COMM TEAM##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Sandra Vernus
Mélanie Beaune
Léa Blandin Colin
Charlotte Coffin
Charlène Humbert
Tom Le Vaillant
Camille Pechon
Coralie Sevin
Raphaelle Smetana
Jérémy Tene
Samantha Tonna

##S110MONTPELLIER IT & WP TEAM##SS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Philippe Ancel
Allan Boubegra
Nicolas Daire
Faustine Jourdan
Raquel Laprea-Febre
Micakel Moya
Florine Ruas
Edward Tralongo





##S110UBISOFT INTERNATIONAL
PRODUCTION HQ##SS 
 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nPRESIDENT & CEO\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Yves Guillemot

EXECUTIVE DIRECTOR, WORLDWIDE STUDIOS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Christine Burguess-Quémard

CHIEF CREATIVE OFFICIER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Serge Hascoët


- LINE PRODUCERS -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nVP, PRODUCTION MANAGER\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Nicolas Schoener

SENIOR LINE PRODUCER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Mickaël Ivorra

ASSOCIATE LINE PRODUCERS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Nicolas Delamare
Théo Gallois
Aaron Wang

PRODUCING COMMUNITY DIRECTOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Vicky Lagarre

TRANSVERSAL PROJECT COORDINATOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Leïla Rimond

TRANSVERSAL PROJECT ASSISTANT
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Théo Derennes

- PRODUCTION AUDITS & PROJECT CLOSING -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
 
PRODUCTION AUDITS & PROJECT
CLOSING DIRECTOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Omar Bouali

LINE PRODUCER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Corentin Huillard

- LINE DESIGNERS -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nVP EDITORIAL\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Olivier Dauba
Yann Masson

CONTENT DIRECTOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Stéphane Varrault

LINE DESIGNER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Robin Tronchon

ASSOCIATE LINE DESIGNERS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Jean-Baptiste Oger
Kamil Nahouri

- EDITORIAL CREATIVE SERVICES -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nVP EDITORIAL\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Tommy François

- EDITORIAL TECHNOLOGY -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nVP EDITORIAL TECHNOLOGY\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Cyril Derouineau

LEAD AI PROGRAMMER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Jonathan Martin

JUNIOR GAMEPLAY PROGRAMMER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Antoine Gargasson

ANIMATION CONTENT DIRECTOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Gilles Monteil

- OPEN INNOVATION ACCELERATOR -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nVP LIVE OPERATIONS\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Anne Blondel Jouin

SENIOR OPEN INNOVATION MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Yves Le Yaouanq

LIVE OPS SHADOW TECH MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Arnaud Fontaine

- RELEASE MANAGEMENT -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
 
RELEASE MANAGEMENT
&
LOCALIZATION DIRECTOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Corentin François

GROUP RELEASE MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Anis Boujaouane

AGE RATING COORDINATOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Hélène Dieumegard

RELEASE MANAGERS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Guillermo Araque
Guillaume Boussinesq
Bruno Gaugain
Paul Lim
Camille Roque

STORE FRONT SPECIALIST
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Tracy Lollia

- UPLAY & ONLINE SERVICES -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nVP UPLAY & CASUAL GAMES\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Stephanie Perotti

ONLINE TECHNOLOGIES MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Philippe Bayle

ONLINE TECHNICAL COORDINATION
MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Fabrice Pierre-Elien

- ONLINE SERVICES TEAM -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \n​BUSINESS DEV DIRECTOR\n​",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Sebastien Courmont​

​ONLINE SERVICES LINE PRODUCER
​]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Codrut Cosmescu

​MARKETING & LOYALTY DIRECTOR
​]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Damien Moret

​MARKETING & LOYALTY GROUP MANAGER
​]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Gwenn Berhault

​EVENTS & COMMUNICATION MANAGER
​]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Audrey Couyras​

​STAR PLAYER PROGRAM COORDINATOR
​]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Pierre-Olivier Luc

​INTERNATIONAL PRODUCT MANAGER
​]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Catherine Duda

​EVENT PROJECT COORDINATOR
​]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Paul Leygonie

- WEB SERVICES TEAM -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nWEB SERVICES MANAGER\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Cyril Beaudaux

ASSOCIATE DIRECTOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Susan Papoz

SENIOR PRODUCT MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Matthew Jordan

SENIOR PROGRAM MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Silviana Socu

PROGRAM MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Sebastien Domergue

PRODUCT OWNER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Anne-Sophie Gourlay

PROJECT MANAGERS 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Elodie Gonay
Jean-Camille Martin
Alexandre Ristic
Axel Schamberger

WEB OPERATIONS MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Lionel Sellam

ASSOCIATE UX DESIGNER 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Léonor Ferrer Catala

ASSOCIATE UX DESIGNER 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Raphaël Debray

UI DESIGNER 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Camille Gagnié

LEAD FRONT-END ENGINEER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Ihor Kuzmenko

SENIOR FRONT-END ENGINEER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Oleksandr Zahorovskyi

FRONT-END ENGINEER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Oleksandr Kozlov
Nikolai Zagniboroda

CREATIVE FRONT-END ENGINEER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Valentyn Zahorodnyi

LIVE TEAM MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Guillaume Pasco

ASSOCIATE LIVE COORDINATOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Melina Raveleau

ASSOCIATE LIVE COORDINATOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Hugo Verger

INFRASTRUCTURE TEAM MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Olivier Denis-Péraldi

TECHNICAL SPECIALIST
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Vivaldo Da Gloria


- FINANCIAL PLANNING
&
STUDIOS OPERATIONS -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
 
VP, FINANCIAL PLANNING,
STUDIO OPERATIONS & QC
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Nicolas Martin

FINANCIAL PLANNING SENIOR DIRECTOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Amin El Kohen

DIRECTOR STUDIO OPERATIONS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Johanne Grange

STUDIO OPERATIONS COORDINATORS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Bénédicte Laborie
Simon Lejarre
Audrey Neimark
Irène Vaillant

- LIVE REVENUES STRATEGY -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nSENIOR MANAGER LIVE REVENUES \n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Maxime Revol

MANAGER LIVE REVENUES  
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Frédéric Kramp
Vincent Morel

JUNIOR LIVE REVENUES ANALYST 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Myriam Ducornet

- EDITORIAL COMMUNICATIONS -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nEDITORIAL COMMUNICATIONS DIRECTOR\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Vincent Dubourdieu

EDITORIAL COMMUNICATIONS
ASSOCIATE DIRECTOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Jean-Baptiste Demaizieres

EDITORIAL COMMUNICATION
COORDINATOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Mickaël Newton

JUNIOR EDITORIAL COMMUNICATION
COORDINATOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Maha Kamal

EVENT CONTENT MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Thibault Jacquet

- EXECUTIVE SUPPORT -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nVP, EDITORIAL OPERATIONS\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Lucile Masson

EDITORIAL EXECUTIVE ASSISTANT
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Agnes Margan

EDITORIAL TECHNICAL COORDINATOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Martial Dubreuil

JUNIOR EDITORIAL PROJECT MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Marie-Lou Dulac

- EDITORIAL USER RESEARCH LAB -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nEDITORIAL USER RESEARCH DIRECTOR\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Alexandre Debrousse

USER RESEARCH MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Max Chauvin

USER RESEARCH R&D PROJECT MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Nicolas Mathieu

USER RESEARCH PROJECT MANAGERS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Yann Bijou
Tristan Dufour
Mélanie Kaladgew

LEAD USER RESEARCHERS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Pierre-Maël Blachere
Stephan Brival
Alizée Mialane
Morgane Schreiber

ASSOCIATE USER RESEARCHERS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Camille Boulc'H
Hugo Chavassieux
Aurélien Fossard
Stephan Ingrand
Mégane Lacroix
Margaux Merciol
Florence Velut

USER RESEARCH MODERATORS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Laurent Cala
Quentin Lourenco
Alexandre Novak

- WORLDWIDE QC -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nWW QC DIRECTOR\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Pierre Jouen

WW QC MANAGERS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Pierre Luc Néron
Mircea Nutu
Navid Shaikh
Ioan Turcanu

- CUSTOMER MANAGEMENT -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nVICE PRESIDENT, CUSTOMER MANAGEMENT\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Stéphane CATHERINE

COMMUNITY TEAM LIVE OPERATIONS MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Colin WARD

COMMUNITY TEAM LEADS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Alexander EICHINGER
Gary SMITH

SOCIAL MEDIA AND COMMUNITY ANALYST
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Jamie THOMPSON

COMMUNITY MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Shane COCKERILL

EMEA CONSUMER RELATIONSHIP CENTER
COMMUNITY TEAM
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Zaid ABAWI
Gehan AMARANAYAKE
James BREEN
Luis BLANCO
James CAMPBELL
Thomas CHAIGNAUD
Oliwia CHRZANOWSKA
Federico CHIESA
Shane COCKERILL
Giuseppe DALICANTE
Clément DAGONNEAU 
Luna FERRARACCIO
David JACKSON
Adam JORDAN
Alan JENNINGS
Rick KLEINSCHMIDT
Johan LINDHOLM
John LLOYD
Zuzanna LUDWIN
Talena MARTINEZ
Luke STEAD
Christoph STUMPFER
Daniil SVIRIDOV
Jevgenijs VAZNICKIS
Dominik VOIGT
Kevin VICIN
Helene WILSON

CUSTOMER SUPPORT LEAD & SHADOWS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Alexander WALKER
Marcel LEWANDOWSKI
Florian RICHTER

HEAD OF CUSTOMER SUPPORT
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Dimitri KARAKASSIDES
     
CUSTOMER SUPPORT
LIVE OPERATIONS MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Andrew MILLMOOR
     
CUSTOMER SUPPORT AREA MANAGERS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Dale MURPHY
Nicole WEEDALL
Ian WILSON
Thibaut PORTE

CUSTOMER SUPPORT KNOWLEDGE TEAM
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Julien DELSARTE
Laurent FOLIO
Christopher FOSTER
Paul HUTCHINSON
Julia STEGEMANN

EMEA CONSUMER RELATIONSHIP CENTER
CUSTOMER SUPPORT TEAM
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Adam GODDARD
Afonso RUAS
Alejandro VALIENTE SILGO
Alena POPOVA
Alexander RUFF
Alexander WALKER
Amos DOUGLAS
Ana VIONDI GONZALEZ
Anastasija DOLGOSEJEVA
André BARBOSA
Andreas KOHLMAYER
Andrew GIBSON
Andrew GREEN
Andrew TOWNSEND
Andrzej MOJKO
Anette LARSSON
Angela AI AI
Anibal MADEIRA
Anthony AUSTIN
Aurelien BEAUPIED
Aurelien TESSIER
Aymeric PILAERT
Bárbara SABIDO
Ben WESTERMAN
Benjamin DIAS
Benjamin MALO
Brandon MURDOCK
Bruno MADEIRA
Bruno PIERSON
Callum MARK
Can KORKMAZ
Carina NILSEN
Carla BERJANO
Carlos NOBRE
Catarina FORMIGO
Cátia VALENTIM
Charlotte EVANS
Chris REID
Cynthia SCHMIDT
Daniel BLACKETT
Daniel DOWSON
Daniel LOW
David JAVAUDIN
David MCCLOSKEY
David OLIVEIRA
David SUROV
Délio PALHEIRO
Diogo LAGE
Dirk PRIEMEL
Dmitry STOROJKOV
Dominik ZNAJDEK
Ekaterina POLIAKOVA
Elvira ALONSO
Fábio HARTING
Felica HANDELMANN
Flavio ESPOSITO
Florian RICHTER
François ROUSSEL
Friedrich BRILLING
Gabriela GOTA
Gary WALKER
Gergely PETENYI
Guy GRIFFIN
Henrique EMILIANO
Hichem TALEB
Hidde KLOOSTERMAN
Holzman SALGUEIRO
Hugo AUTRIC
Iaryna FRANKIVSKA
Ignacio ALONSO
Immanuel SLIJKHUIS
Inna MATTHEWS
Jack GASH
Jack TURNER
Jahn CHRISTIANSEN
Jamie BOWKER
Jasmin NIYONGABO
Jeffrey SLAUGHTER
Jesper ELIASSON
Jethro BELMAN 
João BARRELAS
Joe TOKELL
John TETLOW
Jonathan DAY
Jonay GARCIA-ESTRADA
Jonay MEDINA GARCIA-ESTRADA
Jon-Paul HARRIS
Jordan SMITH
Jorge SERRA
Jose BALSAS
Joshua THOMSON
Kamila STANKIEWICZ
Katarzyna NAYIR
Kenneth JORGENSEN
Kevin GILIO
Kevin TITA
Konstantins JESINSKIS
Lars BERGMANN
Laura DEFFIS
Laurianne FERRANDIS
Liliana LUKASH
Louise PARNELL
Luke STEAD
Luke WOODWARD
Lula WATSON-PALEY
Manon ZANNONE
Manuel FRANCO
Marc TSHIELEKEJA
Marcel LEWANDOWSKI
Marco RIBEIRO
Marek SCHOTT
Maria DO CÉU SANTOS
Maria HELENA LACERDA
Maria LOGACHEVA
Marija USOVA
Mário ROSA
Mark PATTERSON
Mark PLATA
Markus SEREDA
Marlena MYSLEK
Matthias PETZ
Matus HRICIK
Mauro RAMOS
Maxence ARAZAKI
Melina MARUCCI
Michael LUKAS
Michael SPENCE
Michal LEMANSKI
Mohammed MAROUN
Monika DABROWSKA 
Mykyta GORBUNOV
Nathan FURNESS
Nea BUCHBERGER
Neil HETHERINGTON
Nicholas GREENWELL
Nigel BROWN
Nikolett KISS
Nina GORSKIKH
Oleg GULEVSKYY
Olga GUSARCHUK
Oliver MILFERSTADT
Oliver WALZ
Pamela BORRECA
Patricia SEBASTIÃO
Pedro AFONSO
Peter PIROHANIC
Piotr SZYNDLER
Rachel BOWDEN
Renata CORTE REAL
Renata ENACHI
Ricardo AMARAL
Ricardo CENSI
Ricardo GONÇALVES
Rita CARDOSO
Rodrigo GAMA
Rogerio VALENTIM
Romain RODRIGUES
Romans DJOMINS
Roswitha JANCZYK
Sabrina NADEAU
Sarah HINCHCLIFFE-SMITH
Sebastian DENZER
Sebastian FLOHR
Sergej MEDVEDEV
Sérgio  ROSADO
Serhii SALIMOV
Shane PEREIRA
Shannon HASTINGS
Sofia KASIDOU
Stephan MAREK
Steven KEERS
Sven HEMKEN
Tatiana COUREIXAS
Tatiana ONDERCINOVA
Thibaud VERNAY 
Thibault ESTIVALS
Thomas BAKER
Thomas BEACH
Thomas COCKERILL
Thomas HUMBERT
Thomas RINALDI
Tiago BENTO 
Tiago CORREIA
Tiago GONÇALVES
Tobias JÜPTNER
Tomasz OGRODOWCZYK
Tristan ALLOO
Trumaine ODARANILE
Viaceslav BRAZOVSKIJ
Vincent HOUCKHAM
William CAMPBELL
William RAYNER
William RICHARDSON
Wolfgang MÜLLER
Yaroslav ZARICHNYY
Yevheniy BEREZYUK
Yevheniy KURYLYUK 
Yixing CHEN
Ylan SERFATI
Yuri SANTOS

DIRECTOR, CRM & COMMUNITY
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Damien GLORIEUX
     
GROUP MANAGER,
CUSTOMER PROGRAM MANAGEMENT
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Céline PAIVA

PROGRAM MANAGERS,
CUSTOMER MANAGEMENT
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Christopher POWELL
Rosaura MOLINA
Tatjana STOJKOVIC

ASSOCIATE DIRECTOR
COMMUNITY DEVELOPMENT
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Christophe ZERATHE

MANAGERS,
COMMUNITY DEVELOPEMENT
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Antoine EMOND
Alexis VAN DE KERKHOVE
     
CRM GROUP MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Gwenn BERHAULT

CRM CHANNELS MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Nicolas PIERRE

CRM ADSERVING SPECIALIST Jr
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Farouk TAHRI

CRM MARKETING ASSISTANTS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Lucie PRUDHOMME

CRM LIFECYCLE MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Macha DOUKOFF

CRM LIFECYCLE SPECIALISTS Jr
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Pierre KALMES
Jérémie RADELET

CRM OPERATIONS MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Lucas FONTAINE

CRM OPERATIONS SPECIALIST Jr
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Pierre DAVY

EMAILING DESIGNER ASSISTANT 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Faly QUENEA
Mélodie DAGUET

CRM INTEGRATION TEAM LEADER 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Dilara ARDELEAN 

CRM INTEGRATION SPECIALISTS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Eduard-Alexandru ANTIPA
Ana-Maria GIRBAU
Alexandra-Cristina NEAGU

CRM GRAPHIC DESIGNER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Stefan-Laurentiu FICU

CRM DATA ANALYST
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Nicolas TATIN




##S110UBISOFT US##SS 
 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nPRESIDENT, NCSA REGION\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Laurent Detoc

SENIOR VICE PRESIDENT,
SALES & MARKETING 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Tony Key

VICE PRESIDENT,
MARKETING
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Adam Novickas 

SENIOR DIRECTOR,
BRAND MANAGEMENT
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Gary Keith

BRAND MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Jon Bailey

ASSISTANT BRAND MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Johndaniel Morales

BRAND PROJECT MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
TerriLe Reynolds

MARKETING MANAGER, LATAM
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Ana Pia Hopf

MARKETING MANAGER, LATAM
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Luciana Araujo 

SENIOR DIGITAL BUSINESS MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Marcio Canosa Soares

MARKETING COORDINATOR, LATAM
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Joselyn Aguilar 

LATAM MARKETING SPECIALIST
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Debora Carvalho

CONTENT MEDIA MANAGER, CANADA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Philippe-Karl Raposo

CONTENT MARKETING MANAGER, CANADA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Marie-Eve Arseneault

DIGITAL DISTRIBUTION COORDINATOR,
SALES, CANADA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Melissa Scott

CONTENT & CREATIVE SPECIALIST, CANADA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Garinne Bechakjian


- COMMUNICATIONS -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nSENIOR MANAGER, COMMUNICATIONS\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Giancarlo Varanini

COMMUNICATIONS SPECIALIST
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Chris Watters

EDITOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Mikel Reparaz

PRODUCER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Andy Bauman


- PR -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nSENIOR DIRECTOR, PUBLIC RELATIONS\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Tim Cummins

DIRECTOR, PUBLIC RELATIONS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Michael Beadle

SENIOR MANAGER, PUBLIC RELATIONS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Kimberly Kaspar

COORDINATOR, PUBLIC RELATIONS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Neelam Kumar


- DM & WEB -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nVICE PRESIDENT, DIGITAL MARKETING\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Justin Landskron

DIRECTOR, DIGITAL MARKETING
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Ben Swanson

ASSOCIATE DIRECTOR, DIGITAL MARKETING
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
David Macachor

ASSOCIATE DIRECTOR, DIGITAL MARKETING
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Brittney Schaeffer

CONTENT MARKETING MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Will Hyde

PROJECT MANAGER, DIGITAL MARKETING
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Kasey Burt

WEB PRODUCER, DIGITAL MARKETING
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Jessica Torre

WEB CONTENT SPECIALIST,
DIGITAL MARKETING
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Alex Benavides


- SHOPPER MARKETING -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nSENIOR MANAGER, SHOPPER MARKETING\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Paul Audino

SENIOR RETAIL PROGRAM MANAGER,
SHOPPER MARKETING
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Cherrie Chiu

RETAIL MARKETING COORDINATOR,
SHOPPER MARKETING
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Alex De Vera

DIRECTOR, CREATIVE SERVICES
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Michael Hammond

GRAPHIC DESIGNER, CREATIVE SERVICES
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Jasmine Ianneo 

LEAD ARTIST, CREATIVE SERVICES
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Wil Wells

PROJECT MANAGER, CREATIVE SERVICES
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Alan Goldsworthy

MANAGER, COPY EDITING
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Ian Golder

COPY EDITOR II, CREATIVE SERVICES
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Andrew McKeon

COPY EDITOR II, CREATIVE SERVICES
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Heather Golder

MANAGER, GRAPHIC ART PRODUCTION
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Adam Silverman

LEAD GRAPHIC PRODUCTION ARTIST
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Nick Arnett

ASSOCIATE LOCALIZATION PROJECT
MANAGER, CREATIVE SERVICES
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Francois Luong

ASSOCIATE DIRECTOR, BROADCAST PRODUCTION
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Michelle Barta

PRODUCTION MANAGER, VIDEO SERVICES
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Bethynia Cardenas

PROJECT MANAGER, VIDEO SERVICES
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Milenko Skoknic


- PRODUCTION & OPERATIONS -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nVP OPERATIONS\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Rich Kubiszewski

SENIOR DIRECTOR OPERATIONS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Josiane Valverde

PURCHASING MANAGERS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Katrina Medema
Peter Stalsky

PURCHASING COORDINATOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Dawn Le

DIRECTOR, DIGITAL OPERATIONS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Hannah Wolf

SENIOR MANAGER, RELEASE MANAGEMENT
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Shannon Kokoska

MANAGER, RELEASE MANAGEMENT
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Udo Richter

RELEASE MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Joseph Chasan

RELEASE MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Jade Kraus

RELEASE COORDINATOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Ocie Henderson

STOREFRONT OPERATIONS MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Michelle Torres

AGE RATING SPECIALIST
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Andres Chirino


- DIGITAL -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nVICE PRESIDENT, DIGITAL PUBLISHING\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Chris Early

VICE PRESIDENT, DIGITAL SALES 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Brenda Panagrossi

DIGITAL SALES DIRECTOR,
DIGITAL COMMERCE
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Jean Raymond

DIGITAL SALES DIRECTOR,
DIGITAL COMMERCE
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Whitman Shenk

SENIOR DIGITAL SALES MANAGER,
DIGITAL COMMERCE
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Natalie Adt

SENIOR DIGITAL SALES MANAGER,
DIGITAL COMMERCE
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Jim Stadelman 

SENIOR SOCIAL & MOBILE PARTNERSHIP
MANAGER, DIGITAL COMMERCE
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Damian Dale

SENIOR ACCOUNT MANAGER,
DIGITAL COMMERCE
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Ryan Hurth

DIGITAL PRODUCT LIFECYCLE MANAGER,
DIGITAL COMMERCE
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Rommel Hernandez

DIGITAL SALES OPERATIONAL SPECIALIST,
DIGITAL COMMERCE
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Tony Hsu


- BUSINESS DEVELOPMENT -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
 
VICE PRESIDENT,
BUSINESS DEVELOPMENT
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
James Regan

SENIOR DIRECTOR,
BUSINESS DEVELOPMENT
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Arisa Lagunzad


- LEGAL -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nCHIEF LEGAL OFFICER\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Cecile Russeil 

VICE PRESIDENT,
DEPUTY GENERAL COUNSEL
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Joshua Meyer

SENIOR LEGAL COUNSEL
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Celeste Berry

SENIOR CONTRACT MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Charles-Thomas Pélissier

SENIOR CONTRACT MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Charles-Thomas Pélissier





##S110UBISOFT EMEA##SS 
 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nEMEA EXECUTIVE DIRECTOR\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Alain Corre

SENIOR VICE PRESIDENT SALES
& MARKETING
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Geoffroy Sardin

VP MARKETING EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Guillaume Carmona

VP SALES EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Sabine Berthier

DIRECTOR MARKETING EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Pierre Miazga

JUNIOR BRAND MANAGER EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
François Martinez

BRAND MANAGER ASSISTANTS EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Justin Hernandez
Kateryna Golik


- EXPORT -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nMANAGING DIRECTOR\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Rob Cooper

UK SALES DIRECTOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Darren Bowen

HEAD OF CHANNEL MARKETING UK
& EXPORT
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Natalie Williams

UK & EXPORT CHANNEL MARKETING
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Daniel Archbold

EXPORT DIGITAL MARKETING EXECUTIVE
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Alex Phillips


- UNITED-KINGDOM -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nMARKETING DIRECTOR\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Mark Slaughter

GROUP MARKETING MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Chris Place

BRAND MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Wayne Greenwell

BRAND MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Elphege Kolingba


- AUSTRALIA & NEW ZEALAND -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nMANAGING DIRECTOR\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Edward Fong

MARKETING DIRECTOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Mike Kolodzinski

GROUP MARKETING MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Matthew Tang

SENIOR BRAND MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Martin Lefrancois

GROUP BRAND & PR MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Chad Acers

BRAND MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Florian Pralat


- FRANCE -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nMANAGING DIRECTOR\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
John Parkes

MARKETING DIRECTOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Benedicte Germain

GROUP MARKETING MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Jean-Baptiste Desmaizières

BRAND MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Nicolas Deschamps

BRAND MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Nicolas Lejeune

BRAND MANAGER ASSISTANT
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Anthony You

MARKETING & EVENTS COORDINATOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Alicia Bohbot


- ITALY -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nMANAGING DIRECTOR\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Ricardo Cones

MARKETING DIRECTOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Alberto Coco

SENIOR GROUP MARKETING MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Valeria Zaffina

JUNIOR BRAND MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Andrea Lattanzio


- BENELUX & EASTERN COUNTRIES -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nMANAGING DIRECTOR\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Edwin Groeneveld

MARKETING DIRECTOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Marcel Keij

SENIOR BRAND MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Annemieke Boelen

MARKETING MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Xander Valkiers

BRAND MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Julien Petruio


- POLAND -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nGENERAL MANAGER\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Adam Zdrzalek

MARKETING MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Rafal Adasiak

BRAND MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Hubert Hatłas

BRAND MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Anna Kubica


- DENMARK -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nMANAGING DIRECTOR\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Peter Weile

MARKETING MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Morten Ryberg

BRAND MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Sebastian Østfeldt


- RUSSIA -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nGENERAL MANAGER RUSSIA\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Olga Lazareva

SENIOR BRAND & COMMUNICATIONS MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Andrey Yakovlev


- UNITED ARAB EMIRATES -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nMENA MARKETING MANAGER\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Tarek Jisr

MENA PR & DIGITAL MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Malek Teffaha

COMMUNITY REPRESENTATIVE
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Abdel Mahdy
Zaid Abawi


- JAPAN -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nMANAGING DIRECTOR\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Steve Miller

SALES & MARKETING DIRECTOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Yoshihisa Tsuji


- SOUTH-ASIA -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nGENERAL MANAGER\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Keith Chan

MARKETING DIRECTOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Titus Ou

MARKETING MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Leon Chang

BRAND MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Duck Chiang

MARKETING ASSISTANT
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Disc Tang


- KOREA -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nTERRITORY MANAGER\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Sue Hong

SENIOR BRAND MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Johnn Park

LOCALIZATION MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Iris Choi


- CHINA -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nHEAD OF PUBLISHING\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Yang Hai Long

BRAND MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Zhang Shuai




SENIOR GROUP MANAGER
WEB PRODUCING EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Mickaël Lagarde

SENIOR WEB PRODUCER EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Floriane Charles

ASSISTANT WEB PRODUCER EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Nicolas Ferry

ONLINE PROGRAM MANAGER EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Jean Balaya

DIRECTOR MEDIA EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Jean Guerin

GROUP MANAGER MEDIA & ANALYTICS EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Kim Minh Nguyen

TRACKING & ANALYTICS SPECIALISTS EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Jordane Blasco
Philippe Morillon

EMEA MEDIA & ACQUISITION SPECIALIST
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Kevan Boddele
Clémentine Fournier

GROUP MANAGER DIGITAL INFLUENCE
& SOCIAL MEDIA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Pierre Worgague

EMEA SOCIAL MEDIA MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Cédric Leblanc Davidou 
Sarah Izbornicki 

EMEA YOUTUBERS MANAGER
ASSISTANT
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Chloé Llorens

DIRECTOR COMMUNICATION EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Tiphaine Locqueneux-Bianchi

GROUP PR MANAGER EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Zohra Hamiche

PR MANAGER EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Thibault Stordeur

DIRECTOR UBISOFT STORE EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Maxime Bosvieux

DIRECTOR E-COMMERCE
MARKETING EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Sophie Blandin

E-COMMERCE SALES MANAGER EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Camille Thouvenin

EMEA DIGITAL SALES TEAM
DIGITAL SALES MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Sergio Dos Santos
Samuel Naccache
Raphael Rodriguez
Karima Touali
Rose-Marie Nargaud

JUNIOR KEY ACCOUNT MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Antonin Beck
Guillaume Lambert
Arthur Terlier
Marie Serradori

TECHNOLOGICAL PARTNERSHIP
ASSISTANT
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Alan Denis

MANAGER PAPER PARTS &
GRAPHIC STUDIO EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Vincent Hamet

LOCALIZATION SPECIALIST EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Maïté Lerebours

LOCALIZATION SPECIALIST
ASSISTANT EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Camille Raimondo

STUDIO, PREPRESS & QUALITY
MANAGER EMEA 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Axel Robert

ASSOCIATE DIRECTOR MARKETING
PARTNERSHIPS EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Vincent Coudert

MARKETING PARTNERSHIP MANAGER EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Jean-Marie Caradec

SENIOR DIRECTOR LIVE OPERATIONS EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Barthelemy Vaireaux

DATA ANALYST PRODUCTION EMEA
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Francois-Xavier Warszawski
Yannick Bourquin




- UPLAY PC DEVELOPMENT TEAM -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nDEVELOPMENT DIRECTOR\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Pierre Escaich

TECHNICAL DIRECTOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Olof Naessén

CREATIVE DIRECTOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Stephane Jankowski

BUSINESS OPERATIONS DIRECTOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Infran Wirjawan

SENIOR PRODUCER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Ola Holmdahl

ASSOCIATE PRODUCER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Anders Kapusta-Lejczak

PRODUCTION MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Alexander Strandberg

PRODUCTION COORDINATOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Emil Brandt Holm

JUNIOR PRODUCTION COORDINATOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Anne Prytz

ASSOCIATE LIVE PRODUCER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Stéphanie Madelin

LIVE COORDINATOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Joel Jönsson

LIVE OPERATIONS NEWS COORDINATOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Wang Zhe

LEAD PROGRAMMER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Jon Lilja

SENIOR HR PARTNER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Nils Lundqvist

LEAD ONLINE PROGRAMMER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Dominic Lenz
Fredrik Slättman
Mikael Selander

SENIOR PROGRAMMER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Fedor Chinarev
Torben Ludwig
Olafur Waage

PROGRAMMER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Bastian Born
Nicolas Collin
Gustaf Ekberg
Felipe Reinaud
Denys Sokolov
Johan Soräng
Sergii Ushakov

JUNIOR PROGRAMMER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Wai How Tam
Daniel Tischner
Aron Tornberg
Robin Widegren
Kevin Zachrisson

SENIOR WEB DEVELOPER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Marin Nikolovski
Ulf Persson

WEB DEVELOPER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Benjamin Adam
Adam Krauser

SENIOR INFRASTRUCTURE ARCHITECT
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Mattias Erichsén

SENIOR SYSTEM ADMINISTRATOR 
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Elton Agolli
Pawel Warnenski 

SYSTEM ADMINISTRATOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Didrik Stevensson

SENIOR DATABASE ADMINISTRATOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Jesus Alejandro Sanchez Davila

BUSINESS OPERATIONS LEAD
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Morag Doig-Granito

BUSINESS OPERATIONS ASSISTANT
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Eleni Anna Delvenakioti
Damien Weber

COMMUNITY DEVELOPER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Gabriel Begorgis

LIFECYCLE MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Macha Trupin

PRODUCT MANAGEMENT LEAD
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Veith Hellmich

PRODUCT MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Christophe Grandjean
Cain Sinopoulos

TECHNICAL OPERATIONS LEAD
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Markus Holmberg

SUPPORT SPECIALIST
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Samuel Dallaire
Subhi Shehadeh

PRODUCT SPECIALIST
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Adrian Marius Cotiga

LEAD DESIGNER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Maria Rundqvist

UI DESIGNER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Alexandros Dimos
Cassio Lazzarotto De Lima

UX DESIGNER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Arantxa Mendoza
Nikola Ivanov

JUNIOR UX DESIGNER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Oskar Lundkvist

JUNIOR UI DEVELOPER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Anders Sipinen

LEAD ANALYST
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Jakob Brynte

ANALYST
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Javier Gutierrez Barguilla
Cecile Desclaux

LEAD QC
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Magnus Hallenborg

LOCALIZATION MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Medina Enache

- QC TEAM UBISOFT -
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	" \nSUBSIDIARY MANAGING DIRECTOR\n",
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Sebastien Delen

QC STUDIO DIRECTOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Emil Gheorghe

STUDIO MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Adrian Serbanescu

QC UNIT MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Andrei Verzea

UPLAY PC COORDINATOR
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Andrii Chernyshov

UPLAY PC TESTERS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Andrii Khavalyts
Vitalii Nesterenko

JUNIOR UPLAY PC TESTER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Kostiantyn Bezsmertnyi
Sergiy Gorodnychyy
Andrii Hrubskyi
Olena Illienko
Sofiia Oropai
Mariana Panibudlaska
Oleksandr Prykhodko
Olha Shcheholkova
Oleksandr Vasylets
Leonid Zhelezniak
Oleh Zhuk
Yana Smelyk 

IT TEAM MANAGER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Yaroslav Arseniev 

SOFTWARE TESTER
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Iryna Bichuk

JUNIOR SOFTWARE TESTERS
]],
	{
		Class = "TypeImage",
		Scale = 0.7,
		Image = Media_BackCancel
	},
	[[
Svitlana Gretsova
Dmytro Pysanyy
Ruslan Tyshchenko

SPECIAL THANKS
Igor Khlepitko, Robert Pearce


]],
	[[
=====================================

Copyright 2013-2014 RAD Game Tools
and Valve Software
Copyright (c) 2009-2012 Tenacious
Software LLC and Rich Geldreich, Jr.

All Rights Reserved.

Permission is hereby granted, free of
charge, to any person obtaining a copy
of this software and associated
documentation files (the "Software"),
to deal in the Software without
restriction, including without
limitation the rights to use, copy,
modify, merge, publish, distribute,
sublicense, and/or sell copies of the
Software, and to permit persons to
whom the Software is furnished to do
so, subject to the following conditions:

The above copyright notice and this
permission notice shall be included in
all copies or substantial portions
of the Software.

THE SOFTWARE IS PROVIDED "AS IS",
WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT
LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A
PARTICULAR PURPOSE AND NONINFRINGEMENT.
IN NO EVENT SHALL THE AUTHORS OR
COPYRIGHT HOLDERS BE LIABLE FOR ANY
CLAIM, DAMAGES OR OTHER LIABILITY,
WHETHER IN AN ACTION OF CONTRACT,
TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE
SOFTWARE OR THE USE OR OTHER DEALINGS
IN THE SOFTWARE.

]],
	[[
=====================================

LUAJIT -- a Just-In-Time Compiler for
Lua. http://luajit.org/

Copyright (C) 2005-2017 Mike Pall.
All rights reserved.

Permission is hereby granted, free of
charge, to any person obtaining a copy
of this software and associated
documentation files (the "Software"),
to deal in the Software without
restriction, including without limitation
the rights to use, copy, modify, merge,
publish, distribute, sublicense, and/or
sell copies of the Software, and to
permit persons to whom the Software is
furnished to do so, subject to the
following conditions:

The above copyright notice and this
permission notice shall be included in
all copies or substantial portions of
the Software.

THE SOFTWARE IS PROVIDED "AS IS",
WITHOUT WARRANTY OF ANY KIND, EXPRESS
OR IMPLIED, INCLUDING BUT NOT LIMITED
TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND
NONINFRINGEMENT.
IN NO EVENT SHALL THE AUTHORS OR
COPYRIGHT HOLDERS BE LIABLE FOR ANY
CLAIM, DAMAGES OR OTHER LIABILITY,
WHETHER IN AN ACTION OF CONTRACT,
TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE
SOFTWARE OR THE USE OR OTHER DEALINGS
IN THE SOFTWARE.

MIT license:
www.opensource.org/licenses/mit-license.php

]],
	[[
=====================================

LuaJIT includes code from Lua 5.1/5.2,
which has this license statement:

Copyright (C) 1994-2012 Lua.org, PUC-Rio.

Permission is hereby granted, free of
charge, to any person obtaining a copy
of this software and associated
documentation files (the "Software"),
to deal in the Software without
restriction, including without limitation
the rights to use, copy, modify, merge,
publish, distribute, sublicense, and/or
sell copies of the Software, and to
permit persons to whom the Software is
furnished to do so, subject to the
following conditions:

The above copyright notice and this
permission notice shall be included in
all copies or substantial portions of
the Software.

THE SOFTWARE IS PROVIDED "AS IS",
WITHOUT WARRANTY OF ANY KIND, EXPRESS
OR IMPLIED, INCLUDING BUT NOT LIMITED
TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND
NONINFRINGEMENT.
IN NO EVENT SHALL THE AUTHORS OR
COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM,
DAMAGES OR OTHER LIABILITY, WHETHER
IN AN ACTION OF CONTRACT, TORT OR
OTHERWISE, ARISING FROM, OUT OF OR IN
CONNECTION WITH THE SOFTWARE OR THE
USE OR OTHER DEALINGS IN THE SOFTWARE.

]],
	[[
=====================================

LuaJIT includes code from dlmalloc,
which has this license statement:

This is a version (aka dlmalloc) of
malloc/free/realloc written by Doug Lea
and released to the public domain,
as explained at
creativecommons.org/licenses/publicdomain

]],
	[[
=====================================

Copyright 2001-2011 Xiph.Org,
Skype Limited, Octasic,
Jean-Marc Valin, Timothy B. Terriberry,
CSIRO, Gregory Maxwell, Mark Borgerding,
Erik de Castro Lopo

Redistribution and use in source and
binary forms, with or without modification,
are permitted provided that the
following conditions are met:

- Redistributions of source code must
retain the above copyright notice,
this list of conditions and the
following disclaimer.

- Redistributions in binary form must
reproduce the above copyright notice,
this list of conditions and the following
disclaimer in the documentation and/or
other materials provided with the
distribution.

- Neither the name of Internet Society,
IETF or IETF Trust, nor the names of
specific contributors, may be used to
endorse or promote products derived
from this software without specific
prior written permission.

THIS SOFTWARE IS PROVIDED BY THE
COPYRIGHT HOLDERS AND CONTRIBUTORS
"AS IS" AND ANY EXPRESS OR IMPLIED
WARRANTIES, INCLUDING, BUT NOT LIMITED TO,
THE IMPLIED WARRANTIES OF MERCHANTABILITY
AND FITNESS FOR A PARTICULAR PURPOSE
ARE DISCLAIMED. IN NO EVENT SHALL THE
COPYRIGHT OWNER OR CONTRIBUTORS BE
LIABLE FOR ANY DIRECT, INDIRECT,
INCIDENTAL, SPECIAL, EXEMPLARY, OR
CONSEQUENTIAL DAMAGES (INCLUDING,
BUT NOT LIMITED TO, PROCUREMENT OF
SUBSTITUTE GOODS OR SERVICES; LOSS
OF USE, DATA, OR PROFITS; OR BUSINESS
INTERRUPTION) HOWEVER CAUSED AND ON
ANY THEORY OF LIABILITY, WHETHER IN
CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE)
ARISING IN ANY WAY OUT OF THE USE OF
THIS SOFTWARE, EVEN IF ADVISED OF THE
POSSIBILITY OF SUCH DAMAGE.

Opus is subject to the royalty-free
patent licenses which are specified at:

Xiph.Org Foundation:
https://datatracker.ietf.org/ipr/1524/

Microsoft Corporation:
https://datatracker.ietf.org/ipr/1914/

Broadcom Corporation:
https://datatracker.ietf.org/ipr/1526/

]],
	[[
=====================================

Copyright 2019 Alex Hultman and contributors.


Licensed under the Apache License,
Version 2.0 (the "License"); you may not
use this file except in compliance with
the License.

You may obtain a copy of the License at
http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or
agreed to in writing, software
distributed under the License is
distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF
NY KIND, either express or implied.
See the License for the specific
language governing permissions and
limitations under the License.

Apache License
Version 2.0, January 2004
https://www.apache.org/licenses/

]],
	[[
TERMS AND CONDITIONS FOR USE,
REPRODUCTION, AND DISTRIBUTION

1. Definitions.
"License" shall mean the terms and
conditions for use, reproduction,
and distribution as defined by
Sections 1 through 9 of this document.

"Licensor" shall mean the copyright
owner or entity authorized by the
copyright owner that is granting
the License.

"Legal Entity" shall mean the union
of the acting entity and all other
entities that control, are controlled
by, or are under common control with
that entity. For the purposes of this
definition, "control" means (i) the
power, direct or indirect, to cause the
direction or management of such entity,
whether by contract or otherwise,
or (ii) ownership of fifty percent (50%)
or more of the outstanding shares,
or (iii) beneficial ownership of such entity.

"You" (or "Your") shall mean an individual
or Legal Entity exercising permissions
granted by this License.

"Source" form shall mean the preferred
form for making modifications, including
but not limited to software source code,
documentation source, and configuration
files.

"Object" form shall mean any form
resulting from mechanical transformation
or translation of a Source form, including
but not limited to compiled object code,
generated documentation, and conversions
to other media types.

"Work" shall mean the work of authorship,
whether in Source or Object form, made
available under the License, as indicated
by a copyright notice that is included
in or attached to the work (an example
is provided in the Appendix below).

"Derivative Works" shall mean any work,
whether in Source or Object form, that
is based on (or derived from) the Work
and for which the editorial revisions,
annotations, elaborations, or other
modifications represent, as a whole,
an original work of authorship.
For the purposes of this License,
Derivative Works shall not include
works that remain separable from,
or merely link (or bind by name)
to the interfaces of, the Work and
Derivative Works thereof.
]],
	[[
=====================================

"Contribution" shall mean any work
of authorship, including the original
version of the Work and any modifications
or additions to that Work or Derivative
Works thereof, that is intentionally
submitted to Licensor for inclusion
in the Work by the copyright owner
or by an individual or Legal Entity
authorized to submit on behalf of
the copyright owner. For the purposes
of this definition, "submitted" means
any form of electronic, verbal, or
written communication sent to the
Licensor or its representatives,
including but not limited to
communication on electronic mailing
lists, source code control systems,
and issue tracking systems that are
managed by, or on behalf of, the
Licensor for the purpose of discussing
and improving the Work, but excluding
communication that is conspicuously
marked or otherwise designated in
writing by the copyright owner as
"Not a Contribution."

"Contributor" shall mean Licensor and
any individual or Legal Entity on behalf
of whom a Contribution has been received
by Licensor and subsequently incorporated
within the Work.

2. Grant of Copyright License. Subject
to the terms and conditions of this
License, each Contributor hereby grants
to You a perpetual, worldwide,
non-exclusive, no-charge, royalty-free,
irrevocable copyright license to reproduce,
prepare Derivative Works of, publicly
display, publicly perform, sublicense,
and distribute the Work and such
Derivative Works in Source or Object form.

]],
	[[
3. Grant of Patent License. Subject to the
terms and conditions of this License,
each Contributor hereby grants to You
a perpetual, worldwide, non-exclusive,
no-charge, royalty-free, irrevocable
(except as stated in this section) patent
license to make, have made, use, offer
to sell, sell, import, and otherwise
transfer the Work, where such license
applies only to those patent claims
licensable by such Contributor that
are necessarily infringed by their 
Contribution(s) alone or by combination
of their Contribution(s) with the Work
to which such Contribution(s) was
submitted. If You institute patent
litigation against any entity (including
a cross-claim or counterclaim in a lawsuit)
alleging that the Work or a Contribution
incorporated within the Work constitutes
direct or contributory patent infringement,
then any patent licenses granted to You
under this License for that Work shall
terminate as of the date such litigation
is filed.

4. Redistribution. You may reproduce
and distribute copies of the Work or
Derivative Works thereof in any medium,
with or without modifications, and in
Source or Object form, provided that You
meet the following conditions:

(a) You must give any other recipients
of the Work or Derivative Works a copy
of this License; and

(b) You must cause any modified files
to carry prominent notices stating
that You changed the files; and

(c) You must retain, in the Source
form of any Derivative Works that You
distribute, all copyright, patent,
trademark, and attribution notices
from the Source form of the Work,
excluding those notices that do not
pertain to any part of the Derivative
Works; and

]],
	[[
(d) If the Work includes a "NOTICE"
text file as part of its distribution,
then any Derivative Works that You
distribute must include a readable
copy of the attribution notices contained
within such NOTICE file, excluding
those notices that do not pertain to
any part of the Derivative Works, in at
least one of the following places:
within a NOTICE text file distributed
as part of the Derivative Works;
within the Source form or documentation,
if provided along with the Derivative
Works; or, within a display generated
by the Derivative Works, if and wherever
such third-party notices normally appear.
The contents of the NOTICE file are
for informational purposes only and do
not modify the License. You may add
Your own attribution notices within
Derivative Works that You distribute,
alongside or as an addendum to the
NOTICE text from the Work, provided
that such additional attribution
notices cannot be construed as
modifying the License.

You may add Your own copyright statement
to Your modifications and may provide
additional or different license terms
and conditions for use, reproduction,
or distribution of Your modifications,
or for any such Derivative Works as a
whole, provided Your use, reproduction,
and distribution of the Work otherwise
complies with the conditions stated
in this License.

5. Submission of Contributions. Unless
You explicitly state otherwise, any
Contribution intentionally submitted for
inclusion in the Work by You to the
Licensor shall be under the terms and
conditions of this License, without
any additional terms or conditions.
Notwithstanding the above, nothing herein
shall supersede or modify the terms of
any separate license agreement you may
have executed with Licensor regarding
such Contributions.

]],
	[[
6. Trademarks. This License does not
grant permission to use the trade names,
trademarks, service marks, or product
names of the Licensor, except as
required for reasonable and customary
use in describing the origin of the
Work and reproducing the content of
the NOTICE file.

7. Disclaimer of Warranty. Unless required
by applicable law or agreed to in writing,
Licensor provides the Work (and each
Contributor provides its Contributions) on
an "AS IS" BASIS, WITHOUT WARRANTIES OR
CONDITIONS OF ANY KIND, either express or
implied, including, without limitation,
any warranties or conditions of TITLE,
NON-INFRINGEMENT, MERCHANTABILITY, or
FITNESS FOR A PARTICULAR PURPOSE.
You are solely responsible for determining
the appropriateness of using or
redistributing the Work and assume any
risks associated with Your exercise of
permissions under this License.

8. Limitation of Liability. In no event
and under no legal theory, whether in tort
(including negligence), contract, or
otherwise, unless required by applicable
law (such as deliberate and grossly 
negligent acts) or agreed to in writing,
shall any Contributor be liable to You
for damages, including any direct,
indirect, special, incidental, or
consequential damages of any character
arising as a result of this License or
out of the use or inability to use the
Work (including but not limited to
damages for loss of goodwill, work
stoppage, computer failure or malfunction,
or any and all other commercial damages
or losses), even if such Contributor
has been advised of the possibility
of such damages.

9. Accepting Warranty or Additional
Liability. While redistributing the Work
or Derivative Works thereof, You may
choose to offer, and charge a fee for,
acceptance of support, warranty, indemnity,
or other liability obligations and/or
rights consistent with this License.
However, in accepting such obligations,
You may act only on Your own behalf
and on Your sole responsibility, not
on behalf of any other Contributor,
and only if You agree to indemnify,
defend, and hold each Contributor
harmless for any liability incurred by,
or claims asserted against, such
Contributor by reason of your accepting
any such warranty or additional
liability.
]],
	[[
=====================================

libuv is licensed for use as follows:

Copyright (c) 2015-present libuv
project contributors.

Permission is hereby granted, free of
charge, to any person obtaining a copy
of this software and associated
documentation files (the "Software"),
to deal in the Software without
restriction, including without limitation
the rights to use, copy, modify, merge,
publish, distribute, sublicense, and/or
sell copies of the Software, and to
permit persons to whom the Software is
furnished to do so, subject to the
following conditions:

The above copyright notice and this
permission notice shall be included in
all copies or substantial portions of
the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT
WARRANTY OF ANY KIND, EXPRESS OR IMPLIED,
INCLUDING BUT NOT LIMITED TO THE
WARRANTIES OF MERCHANTABILITY, FITNESS
FOR A PARTICULAR PURPOSE AND
NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE
FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF
CONTRACT, TORT OR OTHERWISE, ARISING
FROM, OUT OF OR IN CONNECTION WITH
THE SOFTWARE OR THE USE OR OTHER DEALINGS
IN THE SOFTWARE.

This license applies to parts of libuv
originating from the
https://github.com/joyent/libuv repository:

]],
	[[
Copyright Joyent, Inc. and other Node
contributors. All rights reserved.
Permission is hereby granted, free of
charge, to any person obtaining a copy
of this software and associated
documentation files (the "Software"),
to deal in the Software without
restriction, including without limitation
the rights to use, copy, modify, merge,
publish, distribute, sublicense, and/or
sell copies of the Software, and to
permit persons to whom the Software is
furnished to do so, subject to the
following conditions:

The above copyright notice and this
permission notice shall be included in
all copies or substantial portions of
the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT
WARRANTY OF ANY KIND, EXPRESS OR IMPLIED,
INCLUDING BUT NOT LIMITED TO THE
WARRANTIES OF MERCHANTABILITY, FITNESS
FOR A PARTICULAR PURPOSE AND
NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE
FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
WHETHER IN AN ACTION OF CONTRACT, TORT
OR OTHERWISE, ARISING FROM, OUT OF OR IN
CONNECTION WITH THE SOFTWARE OR THE USE
OR OTHER DEALINGS IN THE SOFTWARE.

This license applies to all parts of
libuv that are not externally maintained
libraries.

The externally maintained libraries used
by libuv are:

- tree.h (from FreeBSD), copyright Niels
Provos. Two clause BSD license.

- inet_pton and inet_ntop implementations,
contained in src/inet.c, are copyright
the Internet Systems Consortium, Inc.,
and licensed under the ISC license.

- stdint-msvc2008.h (from msinttypes),
copyright Alexander Chemeris. Three 
clause BSD license.

- pthread-fixes.c, copyright Google Inc.
and Sony Mobile Communications AB. Three
clause BSD license.

- android-ifaddrs.h, android-ifaddrs.c,
copyright Berkeley Software Design Inc,
Kenneth MacKay and Emergya (Cloud4all,
FP7/2007-2013, grant agreement n° 289016).
Three clause BSD license.
]],
	[[
=====================================

Copyright 2016 The OpenSSL Project Authors.
All Rights Reserved. Licensed under
the Apache License 2.0 (the "License").
You may not use this file except in
compliance with the License. You can
obtain a copy in the file LICENSE in
the source distribution or at
https://www.openssl.org/source/license.html

Apache License
Version 2.0, January 2004
https://www.apache.org/licenses/

TERMS AND CONDITIONS FOR USE,
REPRODUCTION, AND DISTRIBUTION

1. Definitions.

"License" shall mean the terms and
conditions for use, reproduction, and
distribution as defined by Sections 1
through 9 of this document.

"Licensor" shall mean the copyright owner
or entity authorized by the copyright
owner that is granting the License.

"Legal Entity" shall mean the union of the
acting entity and all other entities that
control, are controlled by, or are under
common control with that entity. For the
purposes of this definition, "control"
means (i) the power, direct or indirect,
to cause the direction or management of
such entity, whether by contract or
otherwise, or (ii) ownership of fifty
percent (50%) or more of the outstanding
shares, or (iii) beneficial ownership of
such entity.

]],
	[[
"You" (or "Your") shall mean an individual
or Legal Entity exercising permissions
granted by this License.

"Source" form shall mean the preferred
form for making modifications, including
but not limited to software source code,
documentation source, and configuration
files.

"Object" form shall mean any form resulting
from mechanical transformation or
translation of a Source form, including
but not limited to compiled object code,
generated documentation, and conversions
to other media types.

"Work" shall mean the work of authorship,
whether in Source or Object form, made
available under the License, as indicated
by a copyright notice that is included
in or attached to the work (an example
is provided in the Appendix below).

"Derivative Works" shall mean any work,
whether in Source or Object form, that
is based on (or derived from) the Work
and for which the editorial revisions,
annotations, elaborations, or other
modifications represent, as a whole,
an original work of authorship.
For the purposes of this License,
Derivative Works shall not include
works that remain separable from, or
merely link (or bind by name) to the
interfaces of, the Work and Derivative
Works thereof.

]],
	[[
"Contribution" shall mean any work of
authorship, including the original version
of the Work and any modifications or
additions to that Work or Derivative
Works thereof, that is intentionally
submitted to Licensor for inclusion in
the Work by the copyright owner or by an
individual or Legal Entity authorized to
submit on behalf of the copyright owner.
For the purposes of this definition,
"submitted" means any form of electronic,
verbal, or written communication sent to
the Licensor or its representatives,
including but not limited to communication
on electronic mailing lists, source code
control systems, and issue tracking systems
that are managed by, or on behalf of, the
Licensor for the purpose of discussing and
improving the Work, but excluding
communication that is conspicuously marked
or otherwise designated in writing by the
copyright owner as "Not a Contribution."

"Contributor" shall mean Licensor and any
individual or Legal Entity on behalf of
whom a Contribution has been received by
Licensor and subsequently incorporated
within the Work.

2. Grant of Copyright License. Subject to
the terms and conditions of this License,
each Contributor hereby grants to You a
perpetual, worldwide, non-exclusive,
no-charge, royalty-free, irrevocable
copyright license to reproduce, prepare
Derivative Works of, publicly display,
publicly perform, sublicense, and distribute
the Work and such Derivative Works in Source
or Object form.

]],
	[[
3. Grant of Patent License. Subject to the
terms and conditions of this License, each
Contributor hereby grants to You a perpetual,
worldwide, non-exclusive, no-charge, royalty-
free, irrevocable (except as stated in this
section) patent license to make, have made,
use, offer to sell, sell, import, and
otherwise transfer the Work, where such
license applies only to those patent claims
licensable by such Contributor that are
necessarily infringed by their Contribution(s)
alone or by combination of their
Contribution(s) with the Work to which
such Contribution(s) was submitted. If You
institute patent litigation against any
entity (including a cross-claim or
counterclaim in a lawsuit) alleging that
the Work or a Contribution incorporated
within the Work constitutes direct or
contributory patent infringement, then
any patent licenses granted to You under
this License for that Work shall terminate
as of the date such litigation is filed.

4. Redistribution. You may reproduce and
distribute copies of the Work or Derivative
Works thereof in any medium, with or without
modifications, and in Source or Object form,
provided that You meet the following
conditions:

(a) You must give any other recipients of
the Work or Derivative Works a copy of
this License; and

(b) You must cause any modified files to
carry prominent notices stating that You
changed the files; and

(c) You must retain, in the Source form
of any Derivative Works that You distribute,
all copyright, patent, trademark, and
attribution notices from the Source form of
the Work, excluding those notices that do
not pertain to any part of the Derivative
Works; and

]],
	[[
(d) If the Work includes a "NOTICE" text
file as part of its distribution, then any
Derivative Works that You distribute must
include a readable copy of the attribution
notices contained within such NOTICE file,
excluding those notices that do not
pertain to any part of the Derivative
Works, in at least one of the following
places: within a NOTICE text file
distributed as part of the Derivative
Works; within the Source form or
documentation, if provided along with
the Derivative Works; or, within a display
generated by the Derivative Works, if and
wherever such third-party notices normally
appear. The contents of the NOTICE file
are for informational purposes only and
do not modify the License. You may add
Your own attribution notices within
Derivative Works that You distribute,
alongside or as an addendum to the NOTICE
text from the Work, provided that such
additional attribution notices cannot be
construed as modifying the License.

You may add Your own copyright statement
to Your modifications and may provide
additional or different license terms and
conditions for use, reproduction, or
distribution of Your modifications, or
for any such Derivative Works as a whole,
provided Your use, reproduction, and
distribution of the Work otherwise complies
with the conditions stated in this License.

5. Submission of Contributions. Unless You
explicitly state otherwise, any
Contribution intentionally submitted for
inclusion in the Work by You to the
Licensor shall be under the terms and
conditions of this License, without any
additional terms or conditions.
Notwithstanding the above, nothing herein
shall supersede or modify the terms of any
separate license agreement you may have
executed with Licensor regarding such
Contributions.

]],
	[[
6. Trademarks. This License does not grant
permission to use the trade names,
trademarks, service marks, or product
names of the Licensor, except as required
for reasonable and customary use in
describing the origin of the Work and
reproducing the content of the NOTICE file.

7. Disclaimer of Warranty. Unless required
by applicable law or agreed to in writing,
Licensor provides the Work (and each
Contributor provides its Contributions) on
an "AS IS" BASIS, WITHOUT WARRANTIES OR
CONDITIONS OF ANY KIND, either express
or implied, including, without limitation,
any warranties or conditions of TITLE,
NON-INFRINGEMENT, MERCHANTABILITY, or
FITNESS FOR A PARTICULAR PURPOSE. You are
solely responsible for determining the
appropriateness of using or redistributing
the Work and assume any risks associated
with Your exercise of permissions under
this License.

8. Limitation of Liability. In no event
and under no legal theory, whether in tort
(including negligence), contract, or
otherwise, unless required by applicable
law (such as deliberate and grossly
negligent acts) or agreed to in writing,
shall any Contributor be liable to You
for damages, including any direct, indirect,
special, incidental, or consequential
damages of any character arising as a
result of this License or out of the use
or inability to use the Work (including but
not limited to damages for loss of goodwill,
work stoppage, computer failure or
malfunction, or any and all other commercial
damages or losses), even if such Contributor
has been advised of the possibility of
such damages.

9. Accepting Warranty or Additional Liability.
While redistributing the Work or Derivative
Works thereof, You may choose to offer,
and charge a fee for, acceptance of support,
warranty, indemnity, or other liability
obligations and/or rights consistent with
this License. However, in accepting such
obligations, You may act only on Your own
behalf and on Your sole responsibility, not
on behalf of any other Contributor, and only
if You agree to indemnify, defend, and hold
each Contributor harmless for any liability
incurred by, or claims asserted against,
such Contributor by reason of your accepting
any such warranty or additional liability.
]],
	[[
=====================================

Copyright (c) 2016 Masahiro Wada

Permission is hereby granted, free of
charge, to any person obtaining a copy
of this software and associated
documentation files (the "Software"),
to deal in the Software without restriction,
including without limitation the rights
to use, copy, modify, merge, publish,
distribute, sublicense, and/or sell
copies of the Software, and to permit
persons to whom the Software is
furnished to do so, subject to the
following conditions:

The above copyright notice and this
permission notice shall be included in
all copies or substantial portions of
the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT
WARRANTY OF ANY KIND, EXPRESS OR IMPLIED,
INCLUDING BUT NOT LIMITED TO THE WARRANTIES
OF MERCHANTABILITY, FITNESS FOR A
PARTICULAR PURPOSE AND NONINFRINGEMENT.
IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT
HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES
OR OTHER LIABILITY, WHETHER IN AN ACTION
OF CONTRACT, TORT OR OTHERWISE, ARISING
FROM, OUT OF OR IN CONNECTION WITH THE
SOFTWARE OR THE USE OR OTHER DEALINGS IN
THE SOFTWARE.
]],
	[[
=====================================

Copyright (C) 2005, 2007 Olivier Gay
<olivier.gay@a3.epfl.ch>    
All rights reserved.    

Redistribution and use in source and
binary forms, with or without modification,
are permitted provided that the following
conditions are met:

1. Redistributions of source code must
retain the above copyright notice, this
list of conditions and the following
disclaimer.

2. Redistributions in binary form must
reproduce the above copyright notice,
this list of conditions and the following
disclaimer in the documentation and/or
other materials provided with the
distribution.
3. Neither the name of the project nor
the names of its contributors may be used
to endorse or promote products derived
from this software without specific prior
written permission.    

THIS SOFTWARE IS PROVIDED BY THE
COPYRIGHT HOLDERS AND CONTRIBUTORS
"AS IS" AND ANY EXPRESS OR IMPLIED
WARRANTIES, INCLUDING, BUT NOT LIMITED TO,
THE IMPLIED WARRANTIES OF MERCHANTABILITY
AND FITNESS FOR A PARTICULAR PURPOSE
ARE DISCLAIMED. IN NO EVENT SHALL THE
COPYRIGHT OWNER OR CONTRIBUTORS BE
LIABLE FOR ANY DIRECT, INDIRECT,
INCIDENTAL, SPECIAL, EXEMPLARY, OR
CONSEQUENTIAL DAMAGES (INCLUDING,
BUT NOT LIMITED TO, PROCUREMENT OF
SUBSTITUTE GOODS OR SERVICES; LOSS
OF USE, DATA, OR PROFITS; OR BUSINESS
INTERRUPTION) HOWEVER CAUSED AND ON
ANY THEORY OF LIABILITY, WHETHER IN
CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE)
ARISING IN ANY WAY OUT OF THE USE OF
THIS SOFTWARE, EVEN IF ADVISED OF THE
POSSIBILITY OF SUCH DAMAGE.
]],
	[[
=====================================

Copyright © 2012 NVIDIA Corporation.
All rights reserved.

NOTICE TO USER:

This software is subject to NVIDIA
ownership rights under U.S. and
international Copyright laws.

This software and the information contained
herein are PROPRIETARY and CONFIDENTIAL to
NVIDIA and are being provided solely under
the terms and conditions of an NVIDIA
software license agreement. Otherwise,
you have no rights to use or access this
software in any manner.

If not covered by the applicable NVIDIA
software license agreement:
NVIDIA MAKES NO REPRESENTATION ABOUT THE
SUITABILITY OF THIS SOFTWARE FOR ANY PURPOSE.
IT IS PROVIDED "AS IS" WITHOUT EXPRESS OR
IMPLIED WARRANTY OF ANY KIND. NVIDIA
DISCLAIMS ALL WARRANTIES WITH REGARD TO
THIS SOFTWARE, INCLUDING ALL IMPLIED
WARRANTIES OF MERCHANTABILITY,
NONINFRINGEMENT, AND FITNESS FOR A
PARTICULAR PURPOSE. IN NO EVENT SHALL
NVIDIA BE LIABLE FOR ANY SPECIAL, INDIRECT,
 INCIDENTAL, OR CONSEQUENTIAL DAMAGES,
OR ANY DAMAGES WHATSOEVER RESULTING FROM
LOSS OF USE, DATA OR PROFITS,  WHETHER IN
AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER
TORTIOUS ACTION,  ARISING OUT OF OR IN
CONNECTION WITH THE USE OR PERFORMANCE
OF THIS SOURCE CODE.

U.S. Government End Users.
This software is a "commercial item" as
that term is defined at 48 C.F.R. 2.101
(OCT 1995), consisting  of "commercial
computer  software"  and "commercial
computer software documentation"
as such terms are  used in 48 C.F.R.
12.212 (SEPT 1995) and is provided to
the U.S. Government only as a commercial
end item. Consistent with 48 C.F.R.12.212
and 48 C.F.R. 227.7202-1 through 227.7202-4
(JUNE 1995), all U.S. Government End Users
acquire the software with only those rights
set forth herein.

Any use of this software in individual and
commercial software must include, in the
user documentation and internal comments to
the code, the above Disclaimer (as
applicable) and U.S. Government End
Users Notice.
]],
	[[
=====================================

Copyright (c) 2011 Google, Inc.

Permission is hereby granted, free of
charge, to any person obtaining a copy
of this software and associated
documentation files (the "Software"),
to deal in the Software without restriction,
including without limitation the rights to
use, copy, modify, merge, publish,
distribute, sublicense, and/or sell copies
of the Software, and to permit persons to
whom the Software is furnished to do so,
subject to the following conditions:

The above copyright notice and this
permission notice shall be included in
all copies or substantial portions of
the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT
WARRANTY OF ANY KIND, EXPRESS OR IMPLIED,
INCLUDING BUT NOT LIMITED TO THE WARRANTIES
OF MERCHANTABILITY, FITNESS FOR A
PARTICULAR PURPOSE AND NONINFRINGEMENT.
IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT
HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES
OR OTHER LIABILITY, WHETHER IN AN ACTION
OF CONTRACT, TORT OR OTHERWISE, ARISING
FROM, OUT OF OR IN CONNECTION WITH THE
SOFTWARE OR THE USE OR OTHER DEALINGS IN
THE SOFTWARE.
]],
	[[
=====================================

Copyright © 1994–2017 Lua.org, PUC-Rio. 
Permission is hereby granted, free of
charge, to any person obtaining a copy
of this software and associated
documentation files (the "Software"),
to deal in the Software without restriction,
including without limitation the rights to
use, copy, modify, merge, publish,
distribute, sublicense, and/or sell copies
of the Software, and to permit persons to
whom the Software is furnished to do so,
subject to the following conditions: 
The above copyright notice and this
permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT
WARRANTY OF ANY KIND, EXPRESS OR IMPLIED,
INCLUDING BUT NOT LIMITED TO THE WARRANTIES
OF MERCHANTABILITY, FITNESS FOR A
PARTICULAR PURPOSE AND NONINFRINGEMENT.
IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT
HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES
OR OTHER LIABILITY, WHETHER IN AN ACTION
OF CONTRACT, TORT OR OTHERWISE, ARISING
FROM, OUT OF OR IN CONNECTION WITH THE
SOFTWARE OR THE USE OR OTHER DEALINGS IN
THE SOFTWARE.
]],
	[[
=====================================

This software is based in part on the work 
of the Independent JPEG Group.
]],
	[[
=====================================

picoPNG version 20071020

Copyright (c) 2005-2007 Lode Vandevenne

This software is provided 'as-is', without 
any express or implied warranty. In no event 
will the authors be held liable for any 
damages arising from the use of this software.

Permission is granted to anyone to use this 
software for any purpose, including commercial 
applications, and to alter it and redistribute 
it freely, subject to the following restrictions:

1. The origin of this software must not be 
misrepresented; you must not claim that you 
wrote the original software. If you use this 
software in a product, an acknowledgment in the 
product documentation would be appreciated but 
is not required.

2. Altered source versions must be plainly 
marked as such, and must not be misrepresented 
as being the original software.

3. This notice may not be removed or altered 
from any source distribution.

picoPNG is a PNG decoder in one C++ function. 
Use picoPNG for programs that need only 1 
.cpp file. Apologies for the compact code 
style, it's to make it tiny.


	]],
	{
		Class = "TypeImage",
		Scale = 0.5,
		Image = Media_BackCancel
	},
	{
		Class = "TypeGroup_H",
		Height = 150,
		SubContents = {
			{
				Class = "TypeImage",
				Scale = 0.5,
				Pow22 = true,
				Image = Credits_Testronics
			},
			{
				Class = "TypeGroup_H",
				Width = 50
			},
			{
				Class = "TypeText",
				Text = "Testronic"
			}
		}
	},
	{
		Class = "TypeGroup_H",
		Height = 150,
		SubContents = {
			{
				Class = "TypeImage",
				Scale = 0.5,
				Pow22 = true,
				Image = Credits_Wwise
			},
			{
				Class = "TypeGroup_H",
				Width = 50
			},
			{
				Class = "TypeText",
				Text = "Wwise"
			}
		}
	},
	{
		Class = "TypeGroup_H",
		Height = 150,
		SubContents = {
			{
				Class = "TypeImage",
				Scale = 0.5,
				Pow22 = true,
				Image = Credits_Bink
			},
			{
				Class = "TypeGroup_H",
				Width = 50
			},
			{
				Class = "TypeText",
				Text = "Bink"
			}
		}
	}
}
