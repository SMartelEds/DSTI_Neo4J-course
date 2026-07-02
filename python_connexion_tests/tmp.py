from neo4j import GraphDatabase, Result, RoutingControl
import os
from dotenv import load_dotenv
from pprint import pprint

load_dotenv(".env")
NEO_URI = os.getenv("NEO_URI")
NEO_USR = os.getenv("NEO_USR")
NEO_PWD = os.getenv("NEO_PWD")

driver = GraphDatabase.driver(
    NEO_URI,       
    auth=(NEO_USR, NEO_PWD) 
)

driver.verify_connectivity()

# tmp = []
# with GraphDatabase.driver(NEO_URI, auth=(NEO_USR, NEO_PWD)) as driver:
#     result, summary, keys = driver.execute_query("RETURN COUNT {()} AS count")
#     tmp = result
# print(tmp[0]["count"])


cypher = """
MATCH (p:Person {name: $name})-[r:ACTED_IN]->(m:Movie)
RETURN m.title AS title, r.role AS role
"""
name = "Tom Hanks"

result = driver.execute_query(
    cypher,
    name=name,
    result_transformer_=Result.to_df,
    routing_=RoutingControl.READ  # or simply "r"
)

pprint(result)  # ['Tom Hanks played Woody in Toy Story', ...]


driver.close()


