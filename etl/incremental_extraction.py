import pandas as pd
from pathlib import Path
from sqlalchemy import create_engine,text
from sqlalchemy.exc import SQLAlchemyError
from datetime import datetime

ENGINE = create_engine("mysql+pymysql://root:password@localhost:3306/yt_videos?charset=utf8mb4")

PROJECT_ROOT = Path(__file__).resolve().parent.parent

region_dict = {
    'CA':'Canada',
    'DE':'Germany',
    'FR':'France',
    'GB':'Greater Britain',
    'IN':'India',
    'JP':'Japan',
    'KR':'South Korea',
    'MX':'Mexico',
    'RU':'Russia',
    'US':'USA'
}



def check_connection(engine):
    try:
        with engine.connect() as conn:
            # Execute a lightweight query to force an actual connection
            result = conn.execute(text("SELECT 1"))
            if result.scalar() == 1:
                print("Connection established successfully!")
    except SQLAlchemyError as e:
        print(f"Connection failed: {e}")

def get_batch_date(engine,region):
    # get the latest date of etl run on the file of "region"
    query = text("select max(batch_date) from etl_run_log where region =" \
            ":region")
    latest_date = None
    with engine.connect() as conn:
        latest_date = conn.execute(query, {"region": region}).scalar()
    return latest_date

def extract(region,engine,file_path,latest_date):

    try:
        # read the whole file "file_path"
        df = pd.read_csv(file_path,encoding_errors='ignore')
        # convert mixed format date to pandas datetime
        df['trending_date'] = pd.to_datetime(df['trending_date'],format = "%y.%d.%m")
        
        # if latest date is not present choose the fist date(first row date col) of the file as batch_date else get the min(trending_date) > latest_date
        if latest_date is None:
            batch_date = df.loc[0,"trending_date"]
        else:
            latest_date = pd.to_datetime(latest_date)
            batch_date = df.loc[df["trending_date"] > latest_date, "trending_date"].min()

        if pd.isna(batch_date):
            return 0, None

        print("batch_date = ",batch_date)
        # get the part of dataframe where trending_date = batch_date
        df_new = df[df["trending_date"] == batch_date]
        # add region column to df_new
        df_new['country'] = region
        # load that chunk(df_new) to bronze_videos sql table (if exist drop the table and insert new rows)
        with engine.begin() as conn:
            df_new.to_sql(
                name = "bronze_videos",
                con=conn,
                if_exists='replace',
                index=False)

        # no of rows extracted
        rows_extracted = len(df_new)
        return rows_extracted,batch_date
        

    except SQLAlchemyError as e:
        print("Error sql",e)
    except Exception as e:
        print("Error general",e)

def silver_transform(engine):
    with engine.begin() as conn:
        conn.execute(text("call load_silver()"))

def load_gold(engine):
    with engine.begin() as conn:
        conn.execute(text("call load_gold()"))

def log_etl_run(engine, log_data):
    # log query values
    log_query = text("INSERT INTO etl_run_log(region,batch_date,rows_extracted,rows_loaded, rows_rejected, started_at, finished_at, _error)values (:region,:batch_date,:rows_extracted,:rows_loaded,:rows_rejected,:started_at, :finished_at, :_error)")
    # execute log query
    with engine.begin() as conn:
        conn.execute(log_query,log_data)



files_path = (PROJECT_ROOT / "data").glob("*.csv")

def main():
    for path in files_path:
        start_time = datetime.now().strftime("%H:%M:%S")
        region = region_dict.get(path.name[:2],"Not Defined")
        CSV_PATH = PROJECT_ROOT / path
        batch_date = get_batch_date(ENGINE,region)
        rows_extracted,batch_date = extract(region,ENGINE,CSV_PATH,batch_date)

        if batch_date == None and rows_extracted == 0:
            continue

        silver_transform(ENGINE)
        load_gold(ENGINE)
        
        finished_time = datetime.now().strftime("%H:%M:%S")
        log_data = {"region":region, "batch_date":batch_date,"rows_extracted":rows_extracted,"rows_loaded":rows_extracted,"rows_rejected":0,"started_at":start_time,"finished_at":finished_time,"_error":"None"}
        log_etl_run(ENGINE,log_data)


