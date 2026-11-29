import Foundation

/// What a service call does to the demo household (DemoMode), standing in for
/// Home Assistant: lights, switches and fans turn on and off, covers move,
/// thermostats take a setpoint or mode, the alarm arms, and the music account
/// plays, pauses, skips and moves between speakers. Anything it doesn't know
/// (a remote's key, a script) changes nothing, as a real call would show.
struct DemoServices {
    /// A service call as the app sends it.
    struct Call: Decodable {
        struct Target: Decodable {
            let entityId: String
        }
        let id: Int
        let type: String
        let domain: String
        let service: String
        let target: Target?
        let serviceData: [String: JSONValue]?

        var data: [String: JSONValue] { serviceData ?? [:] }
    }

    /// Titles for the demo's content IDs, so playing a favorite shows its name.
    var titles: [String: String] = [:]

    /// The states that change, in full.
    func apply(_ call: Call, to entities: [HAEntityState], now: Date = Date()) -> [HAEntityState] {
        guard call.type == "call_service", let entityId = call.target?.entityId,
              let entity = entities.first(where: { $0.entityId == entityId }) else { return [] }
        let stamp = ISO8601DateFormatter().string(from: now)

        func changed(state: String? = nil, _ attributes: [String: JSONValue?] = [:]) -> [HAEntityState] {
            var merged = entity.attributes
            for (key, value) in attributes { merged[key] = value ?? nil }
            let newState = state ?? entity.state
            return [HAEntityState(entityId: entity.entityId, state: newState, attributes: merged,
                                  lastChanged: newState == entity.state ? entity.lastChanged : stamp,
                                  lastUpdated: stamp)]
        }
        func number(_ key: String) -> Double? {
            if case .number(let value)? = call.data[key] { return value }
            return nil
        }
        let isOn = !["off", "closed", "unavailable"].contains(entity.state)

        switch (call.domain, call.service) {
        case ("light", "turn_on"):
            var brightness = JSONValue.number(entity.attributeDouble("brightness") ?? 200)
            if let value = number("brightness") { brightness = .number(value) }
            if let percent = number("brightness_pct") { brightness = .number((percent * 255 / 100).rounded()) }
            return changed(state: "on", ["brightness": brightness])
        case ("light", "turn_off"):
            return changed(state: "off", ["brightness": .null])
        case (_, "turn_on") where ["switch", "fan", "input_boolean"].contains(call.domain):
            return changed(state: "on")
        case (_, "turn_off") where ["switch", "fan", "input_boolean", "media_player"].contains(call.domain):
            return changed(state: "off")
        case ("media_player", "turn_on"):
            return changed(state: "idle")
        case (_, "toggle"):
            if call.domain == "light" {
                return isOn ? changed(state: "off", ["brightness": .null]) : changed(state: "on", ["brightness": .number(200)])
            }
            return changed(state: isOn ? "off" : "on")
        case ("fan", "set_percentage"):
            let percent = number("percentage") ?? 0
            return changed(state: percent > 0 ? "on" : "off", ["percentage": .number(percent)])

        case ("cover", "open_cover"):
            return changed(state: "open", ["current_position": .number(100)])
        case ("cover", "close_cover"):
            return changed(state: "closed", ["current_position": .number(0)])
        case ("cover", "set_cover_position"):
            let position = number("position") ?? 0
            return changed(state: position > 0 ? "open" : "closed", ["current_position": .number(position)])

        case ("climate", "set_temperature"):
            var attributes: [String: JSONValue?] = [:]
            if let value = number("temperature") { attributes["temperature"] = .number(value) }
            if let value = number("target_temp_low") { attributes["target_temp_low"] = .number(value) }
            if let value = number("target_temp_high") { attributes["target_temp_high"] = .number(value) }
            return changed(attributes)
        case ("climate", "set_hvac_mode"):
            guard case .string(let mode)? = call.data["hvac_mode"] else { return [] }
            var attributes: [String: JSONValue?] = ["hvac_action": .string(mode == "off" ? "off" : "idle")]
            // A single setpoint for heat or cool, from the range it had.
            if mode == "heat" || mode == "cool", entity.attributeDouble("temperature") == nil {
                let low = entity.attributeDouble("target_temp_low") ?? 68
                let high = entity.attributeDouble("target_temp_high") ?? 74
                attributes["temperature"] = .number(mode == "heat" ? low : high)
            }
            if mode == "heat_cool" {
                attributes["target_temp_low"] = .number(entity.attributeDouble("target_temp_low") ?? 68)
                attributes["target_temp_high"] = .number(entity.attributeDouble("target_temp_high") ?? 74)
            }
            return changed(state: mode, attributes)

        case ("alarm_control_panel", let service) where service.hasPrefix("alarm_arm_"):
            return changed(state: "armed_" + service.dropFirst("alarm_arm_".count))
        case ("alarm_control_panel", "alarm_disarm"):
            return changed(state: "disarmed")

        case ("media_player", "media_play_pause"):
            return changed(state: entity.state == "playing" ? "paused" : "playing",
                           ["media_position_updated_at": .string(stamp)])
        case ("media_player", "media_play"):
            return changed(state: "playing")
        case ("media_player", "media_pause"):
            return changed(state: "paused")
        case ("media_player", "media_next_track"), ("media_player", "media_previous_track"):
            let tracks = ["Golden Hour", "Paper Boats", "Slow Tide", "North Window", "Late Bus"]
            let current = entity.attributeString("media_title").flatMap { tracks.firstIndex(of: $0) } ?? 0
            let step = call.service == "media_next_track" ? 1 : tracks.count - 1
            return changed(state: "playing", [
                "media_title": .string(tracks[(current + step) % tracks.count]),
                "media_position": .number(0),
                "media_position_updated_at": .string(stamp),
            ])
        case ("media_player", "volume_set"):
            return changed(["volume_level": number("volume_level").map(JSONValue.number)])
        case ("media_player", "volume_mute"):
            guard case .bool(let muted)? = call.data["is_volume_muted"] else { return [] }
            return changed(["is_volume_muted": .bool(muted)])
        case ("media_player", "select_source"):
            guard case .string(let source)? = call.data["source"] else { return [] }
            return changed(["source": .string(source)])
        case ("media_player", "play_media"):
            guard case .string(let contentId)? = call.data["media_content_id"] else { return [] }
            return changed(state: "playing", [
                "media_content_id": .string(contentId),
                "media_title": .string(titles[contentId] ?? "Golden Hour"),
                "media_position": .number(0),
                "media_position_updated_at": .string(stamp),
            ])

        default:
            return []
        }
    }
}
