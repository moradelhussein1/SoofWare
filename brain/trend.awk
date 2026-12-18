# BRN-04: Linear trend analysis

BEGIN {
	names[4] = "CPU"
	names[5] = "RAM"
	names[6] = "Disk Free"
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
			continue
		}
		referenceTime = now
		gsub(/[-T:Z]/, " ", referenceTime)
		referenceEpoch = mktime(referenceTime, 1)
		latestEpoch = firstEpoch + latestTime * 60
		if (referenceEpoch - latestEpoch > staleSeconds) {
			printf "%s Trend: unavailable\n", names[i]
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
	}
}
