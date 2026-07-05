import Foundation

enum AircraftType {
    case jet, bizjet, turboprop, light, helicopter, military, glider, unknown

    // SF symbol name used as fallback; actual SVG symbols added in Phase 4
    var symbolName: String {
        switch self {
        case .jet:        return "airplane"
        case .bizjet:     return "airplane"
        case .turboprop:  return "airplane"
        case .light:      return "airplane"
        case .helicopter: return "airplane"
        case .military:   return "airplane"
        case .glider:     return "airplane"
        case .unknown:    return "diamond"
        }
    }
}

// Direct port of the web app's getAircraftType() priority chain
func getAircraftType(category: String?, typeCode: String?, description: String?) -> AircraftType {
    let cat  = category?.uppercased() ?? ""
    let code = typeCode?.uppercased() ?? ""
    let desc = description?.uppercased() ?? ""

    // 1. ADS-B category A7 = rotorcraft
    if cat == "A7" { return .helicopter }

    // 2. Exact helicopter type codes
    if heliExact.contains(code) { return .helicopter }

    // 3. Description keywords
    if heliDescKeywords.contains(where: { desc.contains($0) }) { return .helicopter }

    // 4. Glider categories
    if cat == "B1" || cat == "B4" { return .glider }

    // 5. Military
    if cat == "A6" || militaryCodes.contains(code) { return .military }

    // 6. Turboprop
    if turbopropExact.contains(code) { return .turboprop }

    // 7. Business jet
    if bizjetExact.contains(code) { return .bizjet }

    // 8. Light / GA
    if cat == "A1" || cat == "A2" || lightCodes.contains(code) { return .light }

    // 9. Commercial jet
    if cat == "A3" || cat == "A4" || cat == "A5" { return .jet }

    return .unknown
}

// MARK: - Classification sets

private let heliExact: Set<String> = [
    "R44","R22","EC35","EC45","B06","B407","B429","AS50",
    "H60","UH60","S76","A109","A119","AW139","H145","H175",
    "EC30","BK17","CH47","V22"
]

private let heliDescKeywords: [String] = [
    "HELICOPTER","EUROCOPTER","ROBINSON","SIKORSKY","AGUSTA",
    "VERTOL","CHINOOK","OSPREY","BELL 2","BELL 3","BELL 4",
    "BELL 5","MD 5","MD 6","MD 9"
]

private let turbopropExact: Set<String> = [
    "AT43","AT44","AT45","AT46","AT72","AT73","AT75","AT76",
    "DH8A","DH8B","DH8C","DH8D","SF34","E120","C208","PC12",
    "TBM7","TBM8","TBM9","BE20","BE30","JS41","L410","SW4",
    "MA60","MA600"
]

private let bizjetExact: Set<String> = [
    "GL5T","GL7T","GLEX","G150","G200","G280","G350","G400",
    "G450","G500","G550","G600","G650","C25A","C25B","C25C",
    "C510","C525","C550","C560","C56X","C650","C680","C700",
    "C750","LJ31","LJ35","LJ40","LJ45","LJ55","LJ60","LJ70",
    "LJ75","F2TH","FA10","FA20","FA50","FA7X","FA8X","CL30",
    "CL35","CL60","E55P","E50P","PC24","E545","E550","ASTR",
    "GALX","HDJT","PRM1","BE40","HA4T"
]

private let lightCodes: Set<String> = [
    "C172","C182","C152","C162","C170","C177","C180","C185",
    "C206","C210","C310","C340","C414","C421","PA28","PA32",
    "PA34","PA44","PA46","SR20","SR22","DA40","DA42","DA62",
    "TB20","TB21","M20P","M20T","BE35","BE36","BE55","BE58",
    "BE76","P28A","P28B","P28R","P28T","P32R","AA5","AA5A",
    "AA5B","RV6","RV7","RV8","RV9","RV10","VANS"
]

private let militaryCodes: Set<String> = [
    "F16","F15","F18","F22","F35","A10","B1","B2","B52",
    "C130","C17","C5","E3","E8","KC135","KC10","P8","E2",
    "V22","AV8","T38","T6","U2","SR71","F117","F14"
]
