# BRN-04: Linear trend analysis

BEGIN {
	names[4] = "CPU"
	names[5] = "RAM"
	names[6] = "Disk Free"
    split(thresholds, groups, ";")
    for (i = 4; i <= 6; i++) {
        split(groups[i - 3], values, ",")
        warning[i] = values[1] + 0
        critical[i] = values[2] + 0
        thresholdDirection[i] = values[3]
    }
}

NR == 1 {
	next
}

{
	if ($1 > now) {
		next
	}
	if (rows > 0 && $1 < previous) {
		print("Error: Historical rows are out of order.") > "/dev/stderr"
		failed = 1
		exit 1
	}
	previous = $1
	timestamp = $1
	gsub(/[-T:Z]/, " ", timestamp)
	epoch = mktime(timestamp, 1)
	if (rows == 0) {
		firstEpoch = epoch
	}
	slot = rows % window
	times[slot] = (epoch - firstEpoch) / 60
	for (i = 4; i <= 6; i++) {
		delete samples[slot, i]
		if ($i != "") {
			samples[slot, i] = $i + 0
		}
	}
	rows++
}

END {
	if (failed) {
		exit 1
	}
	print "=== Linear Trend Analysis ==="
	print "Window size:", window
	limit = (rows < window ? rows : window)
	print "Rows in window:", limit
	staleSeconds = ENVIRON["BRAIN_STALE_SECONDS"]
	if (staleSeconds == "") {
		staleSeconds = 15
	}
	if (staleSeconds !~ /^[1-9][0-9]*$/ || length(staleSeconds) > 6) {
		print("Error: Invalid stale timeout.") > "/dev/stderr"
		exit 1
	}
	for (i = 4; i <= 6; i++) {
		n = 0
		sumX = 0
		sumY = 0
		sumXY = 0
		sumXX = 0
		for (j = 0; j < limit; j++) {
			if (! ((j, i) in samples)) {
				continue
			}
			x = times[j]
			y = samples[j, i]
			if (n == 0 || x >= latestTime) {
				latestTime = x
				currentValue = y
			}
			n++
			sumX += x
			sumY += y
			sumXY += x * y
			sumXX += x * x
		}
		denominator = n * sumXX - sumX * sumX
		if (n < 2 || denominator <= 0) {
			printf "%s Trend: insufficient_data\n", names[i]
            printf "%s Reason: Not enough valid measurements at distinct timestamps.\n", names[i]
			continue
		}
		referenceTime = now
		gsub(/[-T:Z]/, " ", referenceTime)
		referenceEpoch = mktime(referenceTime, 1)
		latestEpoch = firstEpoch + latestTime * 60
		if (referenceEpoch - latestEpoch > staleSeconds) {
			printf "%s Trend: unavailable\n", names[i]
            unavailableMetrics++
			printf "%s Reason: Stale data\n", names[i]
			continue
		}
		slope = (n * sumXY - sumX * sumY) / denominator
		predictedValue = currentValue + slope * 30
		if (predictedValue > 100) {
			predictedValue = 100
		}
		if (predictedValue < 0) {
			predictedValue = 0
		}
		if (slope > 0.000001) {
			direction = "increasing"
		} else if (slope < -0.000001) {
			direction = "decreasing"
		} else {
			direction = "stable"
		}
		printf "%s Trend: %s\n", names[i], direction
		printf "%s Slope: %.2f percentage points/minute\n", names[i], slope
		printf "%s Count: %d/%d\n", names[i], n, window
		printf "%s Current Value: %.2f%%\n", names[i], currentValue
		printf "%s Predicted Value (30 min): %.2f%%\n", names[i], predictedValue
        currentSeverity = getSeverity(currentValue, i)
        predictedSeverity = getSeverity(predictedValue, i)
        severityNames[0] = "NORMAL"
        severityNames[1] = "WARNING"
        severityNames[2] = "CRITICAL"
        printf "%s Current Severity: %s\n", names[i], severityNames[currentSeverity]
        printf "%s Predicted Severity: %s\n", names[i], severityNames[predictedSeverity]
        printf "%s Threshold Crossing: %s\n", names[i], (predictedSeverity > currentSeverity ? "YES" : "NO")
        if (predictedSeverity > currentSeverity) {
            printf "%s Explanation: Trend predicts a higher severity within 30 minutes (%.2f%% to %.2f%%).\n", names[i], currentValue, predictedValue
        } else if (predictedSeverity > 0) {
            printf "%s Explanation: Metric is predicted to remain at an abnormal level (%.2f%%).\n", names[i], predictedValue
        } else {
            printf "%s Explanation: Metric is predicted to be within normal limits (%.2f%%).\n", names[i], predictedValue
        }
        predictedSeverities[i] = predictedSeverity
        currentValues[i] = currentValue
        predictedValues[i] = predictedValue
        currentSeverities[i] = currentSeverity
        if (predictedSeverity > currentSeverity) {
            crossingDetected = 1
        }
        validPredictions++
	}
    # BRN-05: Predicted mood
    if (predictedSeverities[6] > 0) {
        predictedMood = "HUNGRY"
    } else if (predictedSeverities[4] > 0 || predictedSeverities[5] > 0) {
        predictedMood = "TIRED"
    } else if (validPredictions == 3) {
        predictedMood = "HAPPY"
    } else {
        predictedMood = "null"
    }
    print "Predicted Mood:", predictedMood
    # BRN-05: Risk level
    if (crossingDetected || predictedSeverities[4] == 2 || predictedSeverities[5] == 2 || predictedSeverities[6] == 2) {
        riskLevel = "HIGH"
    } else if (predictedSeverities[4] == 1 || predictedSeverities[5] == 1 || predictedSeverities[6] == 1) {
        riskLevel = "MEDIUM"
    } else if (validPredictions == 3) {
        riskLevel = "LOW"
    } else {
        riskLevel = "null"
    }
    print "Risk Level:", riskLevel
    # BRN-06: Prediction status
    if (predictedMood != "null") {
        predictionStatus = "ready"
    } else if (unavailableMetrics > 0) {
        predictionStatus = "unavailable"
    } else {
        predictionStatus = "insufficient_data"
    }
    print "Prediction Status:", predictionStatus
    # BRN-06: Select prediction metric
    selectedMetric = 0
    metricKeys[4] = "cpu_percent"
    metricKeys[5] = "ram_percent"
    metricKeys[6] = "disk_free_percent"
    if (predictedMood == "HUNGRY") {
        selectedMetric = 6
    } else if (predictedMood == "TIRED") {
        cpuRisk = (predictedSeverities[4] == 2 || predictedSeverities[4] > currentSeverities[4]) ? 2 : predictedSeverities[4]
        ramRisk = (predictedSeverities[5] == 2 || predictedSeverities[5] > currentSeverities[5]) ? 2 : predictedSeverities[5]
        selectedMetric = (ramRisk > cpuRisk ? 5 : 4)
    }
    if (selectedMetric != 0) {
        print "Selected Metric:", metricKeys[selectedMetric]
        printf "Selected Current Value: %.2f\n", currentValues[selectedMetric]
        printf "Selected Predicted Value: %.2f\n", predictedValues[selectedMetric]
    } else {
        print "Selected Metric: null"
        print "Selected Current Value: null"
        print "Selected Predicted Value: null"
    }
}

# BRN-05: Threshold classification

function getSeverity(value, metric) {
    if (thresholdDirection[metric] == "high") {
        if (value >= critical[metric])
            return 2
        if (value >= warning[metric])
            return 1
    } else {
        if (value <= critical[metric])
            return 2
        if (value <= warning[metric])
            return 1
    }
    return 0
}
