# YouTube Trending Videos: Incremental Data Warehouse

An incremental ETL pipeline that loads the Kaggle [Trending YouTube Video Statistics](https://www.kaggle.com/datasets/datasnaek/youtube-new) dataset into a MySQL warehouse, **one trending day per run**, using the medallion architecture.

![Pipeline architecture](docs/architecture.svg)

## Design

| Area | Choice |
|---|---|
| Architecture | Medallion (bronze, silver, gold) |
| Extraction method | Pull |
| Extract type | Incremental |
| Extract technique | File parsing (CSV with pandas) |
| Load | Batch, incremental upsert |
| History | SCD type 1 (overwrite) |
| Orchestration | systemd timer, daily (simulated using one minute) |

## How it works

For each region file:

1. Read the last loaded date (the watermark) from `etl_run_log`.
2. Pick the next trending date in the file. Missing dates are skipped naturally, and nothing happens at the end of the data.
3. **Bronze:** replace `bronze_videos` with that day's raw rows.
4. **Silver:** rebuild `clean_videos` with typed and cleaned values.
5. **Gold:** upsert the dimensions and the fact table.
6. Log the run. The watermark moves only after gold has loaded.

Each run parses the whole CSV, but loads only one date into the warehouse.

## Gold model

![Star Schema](docs/data_model.png)
| Table | Grain | Key |
|---|---|---|
| `fact_trending_videos` | video, country, trending date | unique `(video_key, geo_id, trending_date)` |
| `dim_videos` | one video | `video_key` |
| `dim_geo` | one country | `geo_id` |

Views, likes, dislikes and comment counts are running totals, so don't sum them across dates.

For existing videos, `category_id` and the three status flags are overwritten only by data that is the same age or newer (`last_seen_date`).

## Project structure

```
etl/incremental_extraction.py   pipeline entry point
sql/                            schemas and stored procedures
docs/architecture.svg           diagram
data/                           CSV files (not committed)
```

## Setup

Requires Python 3, MySQL 8 and Ubuntu (for the timer).

```bash
python3 -m venv .venv
.venv/bin/pip install pandas sqlalchemy pymysql cryptography

mysql -u root -p -e "CREATE DATABASE yt_videos CHARACTER SET utf8mb4"
for f in ddl silver_schema gold_schema load_silver_proc load_gold_proc; do
  mysql -u root -p yt_videos < sql/$f.sql
done
```

Put the dataset's CSV files (`USvideos.csv`, `CAvideos.csv`, ...) in `data/`, set your MySQL login in `ENGINE` inside the script, then run:

```bash
.venv/bin/python etl/incremental_extraction.py
```

## Orchestration

From the project folder:

```bash
mkdir -p ~/.config/systemd/user

cat > ~/.config/systemd/user/yt-etl.service << UNIT
[Unit]
Description=YouTube incremental ETL

[Service]
Type=oneshot
WorkingDirectory=$PWD
Environment=PYTHONUNBUFFERED=1
ExecStart="$PWD/.venv/bin/python" "$PWD/etl/incremental_extraction.py"
UNIT

cat > ~/.config/systemd/user/yt-etl.timer << UNIT
[Unit]
Description=Run YouTube ETL

[Timer]
OnCalendar=minutely
AccuracySec=1s

[Install]
WantedBy=timers.target
UNIT

systemctl --user daemon-reload
systemctl --user enable yt-etl.timer
systemctl --user restart yt-etl.timer
```

- Logs: `journalctl --user -u yt-etl.service -f`
- Stop: `systemctl --user disable --now yt-etl.timer`
- For real daily runs, use `OnCalendar=daily` and `Persistent=true`.

## Limitations

- `video_key` is a hash of title, channel and publish time, so a renamed video or channel appears as a new video.
- Category names are not loaded yet.
- Failed runs appear in the system journal, not in `etl_run_log`.
- Undecodable characters in some CSV files are dropped.