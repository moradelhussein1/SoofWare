# BRN-11: Analytics JSON validation

def percentage:
    if type == "number"
    then . >= 0 and . <= 100
    else false
    end;

def nullablePercentage:
    . == null or percentage;

def utcTimestamp:
    if type == "string" then
        test("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$")
        and (try ((fromdateiso8601 | todateiso8601) == .) catch false)
    else false
    end;

def dateString:
    if type == "string" then
        test("^[0-9]{4}-[0-9]{2}-[0-9]{2}$")
        and (. as $day |
            try (($day + "T00:00:00Z" | fromdateiso8601 |
                todateiso8601) == ($day + "T00:00:00Z"))
            catch false)
    else false
    end;

def validWeeklyMemory:
    type == "object"
    and has("worst_day")
    and has("health_score")
    and has("reason")
    and (.worst_day == null or (.worst_day | dateString))
    and (.health_score | nullablePercentage)
    and ((.worst_day == null) == (.health_score == null))
    and (.reason | type == "string" and length > 0);

def validAchievement:
    type == "object"
    and has("id")
    and has("unlocked")
    and has("progress_percent")
    and has("unlocked_at")
    and (.id | type == "string")
    and (.unlocked | type == "boolean")
    and (.progress_percent | percentage)
    and (
        if .unlocked then
            .progress_percent == 100
            and (.unlocked_at | utcTimestamp)
        else
            .progress_percent < 100
            and .unlocked_at == null
        end
    );

def validAchievements:
    type == "array"
    and length == 5
    and all(.[]; validAchievement)
    and (
        (map(.id) | sort) == [
            "cool_processor_24h",
            "healthy_week_7d",
            "no_fever_24h",
            "no_zombies_24h",
            "rambo_survivor_24h"
        ]
    );

type == "object"
and has("timestamp")
and has("health_score")
and has("weekly_memory")
and has("achievements")
and (.timestamp | utcTimestamp)
and (.health_score | nullablePercentage)
and (.weekly_memory | validWeeklyMemory)
and (.achievements | validAchievements)
and (
    .timestamp as $timestamp |
    all(.achievements[];
        .unlocked_at == null or .unlocked_at <= $timestamp)
)
