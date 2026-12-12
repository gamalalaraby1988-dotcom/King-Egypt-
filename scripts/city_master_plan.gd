extends RefCounted
class_name CityMasterPlan
## المرجع الرسمي الوحيد لتوزيع مباني KING OF EGYPT CITY.
## لا تُضاف مبانٍ مرئية خارج BUILDINGS؛ المعالم الطبيعية والطرق والساحات مدرجة منفصلة.
## الكازينو وVIP جناحان داخل القصر الملكي وليسا مبنيين مستقلين.
## المباني المستقلة الأربعة الملغاة لا تعود إلى BUILDINGS؛ دخول الشقة يتم من قائمة النقل السريع المعتمدة.

const BUILDINGS := [
	{"id":"royal_palace","name":"ROYAL PALACE","district":"المنطقة الملكية","role":"قاعة العرش والاحتفالات والكازينو الأوروبي وصالة VIP والحديقة الداخلية"},
	{"id":"royal_bank","name":"ROYAL BANK","district":"المنطقة الملكية","role":"الخدمات المالية داخل المدينة"},

	{"id":"supermarket","name":"SUPERMARKET","district":"المنطقة التجارية","role":"الاحتياجات اليومية"},
	{"id":"market","name":"COMMERCIAL MARKET","district":"المنطقة التجارية","role":"المحال والأكشاك التجارية"},
	{"id":"employment_center","name":"EMPLOYMENT CENTER","district":"المنطقة التجارية","role":"الوظائف والتسجيل"},
	{"id":"main_restaurant","name":"MAIN RESTAURANT","district":"المنطقة التجارية","role":"المطعم والطلبات"},
	{"id":"royal_cafe","name":"ROYAL CAFE","district":"المنطقة التجارية","role":"المقهى والجلوس والتفاعل الاجتماعي"},
	{"id":"commercial_services","name":"COMMERCIAL SERVICES","district":"المنطقة التجارية","role":"الخدمات المساندة للمتاجر"},

	{"id":"apartment_palace_1","name":"APARTMENT PALACE 1","district":"المنطقة السكنية","role":"شقق مستقلة للاعبين"},
	{"id":"apartment_palace_2","name":"APARTMENT PALACE 2","district":"المنطقة السكنية","role":"شقق مستقلة للاعبين"},
	{"id":"apartment_palace_3","name":"APARTMENT PALACE 3","district":"المنطقة السكنية","role":"شقق مستقلة للاعبين"},
	{"id":"apartment_palace_4","name":"APARTMENT PALACE 4","district":"المنطقة السكنية","role":"شقق مستقلة للاعبين"},

	{"id":"cinema","name":"CINEMA","district":"المنطقة الترفيهية","role":"العروض السينمائية"},
	{"id":"royal_theater","name":"ROYAL THEATER","district":"المنطقة الترفيهية","role":"العروض والفعاليات"},
	{"id":"stadium","name":"SPORTS STADIUM","district":"المنطقة الترفيهية","role":"الأنشطة والمنافسات الرياضية"},
	{"id":"sports_club","name":"SPORTS CLUB","district":"المنطقة الترفيهية","role":"الرياضة واللياقة"},
	{"id":"water_city","name":"WATER CITY","district":"المنطقة الترفيهية","role":"الأنشطة المائية"},
	{"id":"daily_arcade","name":"DAILY ARCADE","district":"المنطقة الترفيهية","role":"الفعاليات اليومية والماكينات"},

	{"id":"police_station","name":"POLICE STATION","district":"منطقة الخدمات","role":"مبنى تطوير فقط دون مهام أو وظائف شرطية"},
	{"id":"courthouse","name":"COURTHOUSE","district":"منطقة الخدمات","role":"الخدمات القضائية"},
	{"id":"fire_rescue","name":"FIRE & RESCUE STATION","district":"منطقة الخدمات","role":"الطوارئ والإنقاذ"},
	{"id":"train_station","name":"TRAIN STATION","district":"منطقة الخدمات","role":"النقل العام"},
	{"id":"fuel_station","name":"FUEL STATION","district":"منطقة الخدمات","role":"خدمة المركبات"},

	{"id":"royal_yacht_club","name":"ROYAL BEACH CLUB","district":"منطقة الميناء والنيل","role":"الأنشطة الشاطئية والرياضات البحرية دون مرسى"},

	{"id":"adventure_center","name":"ADVENTURE CENTER","district":"منطقة المغامرات والجبل","role":"الأنشطة والمغامرات"},
	{"id":"desert_lodge","name":"ROYAL DESERT LODGE","district":"منطقة المغامرات والجبل","role":"الإقامة والأنشطة الصحراوية"},
	{"id":"mountain_temple","name":"ROYAL MOUNTAIN TEMPLE","district":"منطقة المغامرات والجبل","role":"معلم وموقع استكشاف"}
]


const PALACE_INTERIORS := [
	{"id":"throne_hall","name":"ROYAL THRONE HALL"},
	{"id":"celebration_hall","name":"CELEBRATION HALL"},
	{"id":"european_vip_casino","name":"EUROPEAN CASINO"},
	{"id":"vip_lounge","name":"VIP LOUNGE"},
	{"id":"royal_indoor_garden","name":"ROYAL INDOOR GARDEN"}
]

const LANDMARKS := [
	"الأهرامات",
	"أبو الهول",
	"البوابة الملكية",
	"الميدان الملكي",
	"الحدائق والساحات العامة",
	"مارينا النيل",
	"الممشى البحري",
	"مرسى اليخوت",
	"السفينة الملكية",
	"سفينة الحضارات الخمس",
	"طريق الجبل",
	"استراحتا طريق الجبل",
	"منصات المشاهدة",
	"قمة الملوك",
	"المخيم الصحراوي",
	"الطرق الرئيسية والفرعية",
	"مواقف السيارات والجراجات"
]

const CANCELLED_FEATURES := ["المنتجع الملكي"]

static func get_building_count() -> int:
	return BUILDINGS.size()

static func get_building_by_id(building_id: String) -> Dictionary:
	for building in BUILDINGS:
		if str(building.get("id", "")) == building_id:
			return building
	return {}

static func is_approved_building(building_id: String) -> bool:
	return not get_building_by_id(building_id).is_empty()
