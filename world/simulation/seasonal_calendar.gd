class_name SeasonalCalendar
extends RefCounted

const SEASONS := ["spring","monsoon","autumn","winter"]
const SEASON_META := {
	"spring": {"name":"Spring (Basanta)","rainfall":0.95,"temperature":0.72,"evaporation":0.012},
	"monsoon": {"name":"Monsoon (Barkha)","rainfall":1.50,"temperature":0.80,"evaporation":0.008},
	"autumn": {"name":"Autumn (Sharad)","rainfall":0.85,"temperature":0.62,"evaporation":0.011},
	"winter": {"name":"Winter (Shishir)","rainfall":0.52,"temperature":0.38,"evaporation":0.009},
}
const MONTHS := ["Chaitra","Baisakh","Jestha","Ashadh","Shrawan","Bhadra","Ashwin","Kartik","Mangsir","Poush","Magh","Falgun"]


static func make_state(ticks_per_day: int = 120, days_per_season: int = 6) -> Dictionary:
	return {
		"ticks_per_day": maxi(20,ticks_per_day),
		"days_per_season": maxi(1,days_per_season),
		"day": 1,
		"month": 1,
		"season": "spring",
		"year": 1,
	}


static func advance(calendar: Dictionary, tick: int) -> Dictionary:
	var tpd := maxi(20,int(calendar.get("ticks_per_day",120)))
	var dps := maxi(1,int(calendar.get("days_per_season",6)))
	var dpy := dps * SEASONS.size()
	var total_days := tick / tpd
	var year := total_days / dpy + 1
	var day_of_year := total_days % dpy
	var season_index := clampi(day_of_year / dps,0,SEASONS.size()-1)
	var day_in_season := day_of_year % dps + 1
	var month := clampi((day_of_year * 12) / dpy + 1,1,12)
	calendar.day = day_in_season
	calendar.month = month
	calendar.season = SEASONS[season_index]
	calendar.year = year
	return calendar


static func season_info(season_id: String) -> Dictionary:
	return SEASON_META.get(season_id,SEASON_META["spring"])


static func rainfall_modifier(calendar: Dictionary) -> float:
	return float(season_info(str(calendar.get("season","spring"))).rainfall)


static func temperature_proxy(calendar: Dictionary) -> float:
	return float(season_info(str(calendar.get("season","spring"))).temperature)


static func evaporation_rate(calendar: Dictionary) -> float:
	return float(season_info(str(calendar.get("season","spring"))).evaporation)


static func format_date(calendar: Dictionary) -> String:
	var season_id := str(calendar.get("season","spring"))
	var month_idx := clampi(int(calendar.get("month",1))-1,0,MONTHS.size()-1)
	return "Year %d · %s · %s · Day %d" % [
		int(calendar.get("year",1)),
		str(season_info(season_id).name),
		MONTHS[month_idx],
		int(calendar.get("day",1)),
	]
