CREATE TABLE IF NOT EXISTS rsg_reputation (
    citizenid VARCHAR(12) NOT NULL,
    track VARCHAR(24) NOT NULL,
    points INT NOT NULL DEFAULT 0,
    name VARCHAR(60) NOT NULL DEFAULT '',
    decayed INT UNSIGNED NOT NULL DEFAULT 0,
    updated INT UNSIGNED NOT NULL DEFAULT 0,
    PRIMARY KEY (citizenid, track),
    KEY track_points (track, points)
);
CREATE TABLE IF NOT EXISTS rsg_reputation_log (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    citizenid VARCHAR(12) NOT NULL,
    track VARCHAR(24) NOT NULL,
    delta INT NOT NULL,
    points_after INT NOT NULL,
    reason VARCHAR(40) NOT NULL,
    source VARCHAR(40) NOT NULL DEFAULT '',
    actor VARCHAR(12) NULL,
    capped TINYINT UNSIGNED NOT NULL DEFAULT 1,
    created INT UNSIGNED NOT NULL,
    KEY citizen_id (citizenid, id),
    KEY actor_reason (actor, reason, created)
);
