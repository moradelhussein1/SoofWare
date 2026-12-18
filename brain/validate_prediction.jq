type == "object" and
(keys == [
    "current_value",
    "horizon_minutes",
    "metric",
    "predicted_mood",
    "predicted_value",
    "reason",
    "risk_level",
    "status",
    "timestamp"
]) and
(.timestamp | type == "string" and test("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$")) and
(.horizon_minutes == 30) and
(.status == "ready" or .status == "insufficient_data" or .status == "unavailable") and
(.reason | type == "string" and length > 0) and
(if .status != "ready" then
    .predicted_mood == null and
    .risk_level == null and
    .metric == null and
    .current_value == null and
    .predicted_value == null
elif .predicted_mood == "HAPPY" then
    .risk_level == "LOW" and
    .metric == null and
    .current_value == null and
    .predicted_value == null
else
    (
        (.predicted_mood == "TIRED" and
        (.metric == "cpu_percent" or .metric == "ram_percent"))
        or
        (.predicted_mood == "HUNGRY" and
        .metric == "disk_free_percent")
    ) and
    (.risk_level == "HIGH" or .risk_level == "MEDIUM") and
    (.current_value | type == "number" and . >= 0 and . <= 100) and
    (.predicted_value | type == "number" and . >= 0 and . <= 100)
end)
