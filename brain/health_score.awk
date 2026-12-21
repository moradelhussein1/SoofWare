# BRN-08: System health score functions

function classifyMetric(value, warning, critical, direction) {

    if (value == "")
        return "unavailable"

    if (direction == "high") {

        if (value >= critical)
            return "critical"

        if (value >= warning)
            return "warning"

        return "normal"
    }

    if (direction == "low") {

        if (value <= critical)
            return "critical"

        if (value <= warning)
            return "warning"

        return "normal"
    }

    return "unavailable"
}

function retainedWeight(condition, weight) {

    if (condition == "normal")
        return weight

    if (condition == "warning")
        return weight * 0.5

    if (condition == "critical")
        return 0

    return -1
}

# Initialize metric weights
function initializeWeights() {
    weights["cpu_percent"] = 25
    weights["ram_percent"] = 20
    weights["disk_free_percent"] = 20
    weights["temperature_c"] = 15
    weights["normalized_load"] = 10
    weights["swap_percent"] = 5
    weights["zombie_count"] = 5
}

# Calculate normalized system load
function normalizedLoad(load, cores) {
    if (load == "" || cores == "" || cores <= 0)
        return ""

    return load / cores
}

# Calculate weighted health score
function calculateHealth(values, warnings, criticals, directions, minCoverage,
                         metric, condition, points, earned, available) {

    earned = 0
    available = 0

    for (metric in weights) {

        condition = classifyMetric(values[metric], warnings[metric], criticals[metric], directions[metric])

        points = retainedWeight(condition, weights[metric])

        if (points < 0)
            continue

        available += weights[metric]
        earned += points
    }

    healthCoverage = available

    if (available == 0 || available < minCoverage)
        return "null"

    return earned / available * 100
}
