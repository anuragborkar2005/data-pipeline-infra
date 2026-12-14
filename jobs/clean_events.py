"""Glue 4.0 PySpark ETL job: clean raw clickstream JSON events into partitioned Parquet."""

import sys
from awsglue.context import GlueContext
from awsglue.job import Job
from awsglue.utils import getResolvedOptions
from pyspark.context import SparkContext
from pyspark.sql import functions as F


def main() -> None:
    args = getResolvedOptions(
        sys.argv,
        ["JOB_NAME", "source_path", "target_path", "database_name"],
    )
    sc = SparkContext()
    glue_ctx = GlueContext(sc)
    spark = glue_ctx.spark_session
    job = Job(glue_ctx)
    job.init(args["JOB_NAME"], args)

    raw_df = spark.read.json(args["source_path"])

    curated_df = (
        raw_df.filter(F.col("event_id").isNotNull() & F.col("user_id").isNotNull())
        .withColumn("event_ts", F.to_timestamp(F.col("event_ts")))
        .withColumn("dt", F.to_date(F.col("event_ts")))
        .dropDuplicates(["event_id"])
    )

    (
        curated_df.write.mode("append")
        .partitionBy("dt")
        .parquet(args["target_path"])
    )

    job.commit()


if __name__ == "__main__":
    main()
