// Create constraints
CREATE CONSTRAINT Person_personId IF NOT EXISTS
FOR (x:Person)
REQUIRE x.personId IS UNIQUE;

CREATE CONSTRAINT Location_LocationId IF NOT EXISTS
FOR (x:Location)
REQUIRE x.locationId IS UNIQUE;

CREATE CONSTRAINT Visit_VisitId IF NOT EXISTS
FOR (x:Visit)
REQUIRE x.visitId IS UNIQUE;

// Load Person Nodes
LOAD CSV WITH HEADERS FROM 'file:///person_nodes.csv' AS row
MERGE (p:Person {personId: toInteger(row.person_id)})
SET
p.personName = row.person_name,
p.healthStatus = row.health_status,
p.testResultTime = row.test_result_time,
p.residenceLatitude = row.residence_latitude,
p.residenceLongitude = row.residence_longitude;

// Load Location Nodes
LOAD CSV WITH HEADERS FROM 'file:///location_nodes.csv' AS row
MERGE (l:Location {locationId: toInteger(row.location_id)})
SET
l.locationName = row.location_name,
l.locationType = row.location_type;

// Load Visit Nodes
LOAD CSV WITH HEADERS FROM 'file:///visit_nodes.csv' AS row
MERGE (v:Visit {visitId: toInteger(row.visit_id)})
SET
v.personId = toInteger(row.person_id),
v.locationId = toInteger(row.location_id),
v.visitStart = row.visit_start,
v.visitEnd = row.visit_end;

// Relationship VISITS_LOCATION (between Person and Location)
LOAD CSV WITH HEADERS
FROM 'file:///visit_nodes.csv' AS row
MATCH (p:Person {personId: toInteger(row.person_id)})
MATCH (l:Location {locationId: toInteger(row.location_id)})
MERGE (p)-[r:VISITS_LOCATION]->(l)
SET r.visitStart = row.visit_start,
r.visitEnd = row.visit_end;

// Relationship MAKES_VISIT (between Person and Visit)
LOAD CSV WITH HEADERS
FROM 'file:///visit_nodes.csv' AS row
MATCH (p:Person {personId: toInteger(row.person_id)})
MATCH (v:Visit {visitId: toInteger(row.visit_id)})
MERGE (p)-[r:MAKES_VISIT]->(v)
SET r.visitStart = row.visit_start,
r.visitEnd = row.visit_end;

// Relationship TO_ESTABLISHMENT (between Visit and Location)
LOAD CSV WITH HEADERS
FROM 'file:///visit_nodes.csv' AS row
MATCH (v:Visit {visitId: toInteger(row.visit_id)})
MATCH (l:Location {locationId: toInteger(row.location_id)})
MERGE (v)-[r:TO_ESTABLISHMENT]->(l);

// Exercise 1
MATCH (p:Person {healthStatus: 'Infected'})
WITH COUNT(p) AS Total_Infected
MATCH (q:Person {healthStatus: 'Healthy'})
WITH Total_Infected, COUNT(q) AS Total_Healthy
RETURN Total_Infected, Total_Healthy;

// Exercise 2
MATCH (p1:Person {healthStatus: 'Infected'})-[:VISITS_LOCATION]->(l:Location)<-[:VISITS_LOCATION]-(p2:Person {healthStatus: 'Healthy'})
RETURN p2.personName AS Healthy_Person, p1.personName AS Person_Infected, l.locationName AS Location;

// Exercise 3
MATCH path = (p1:Person {personName: 'Maxwell Ramirez'})-[v1:VISITS_LOCATION]->(l:Location)<-[v2:VISITS_LOCATION]-(p2:Person {healthStatus: 'Healthy'})
WHERE v1.visitEnd <= v2.visitStart
RETURN path;

// Exercise 4
MATCH (p1:Person {personName: 'Maxwell Ramirez'})-[v1:VISITS_LOCATION]->(l:Location)<-[v2:VISITS_LOCATION]-(p2:Person {healthStatus: 'Healthy'})
WHERE v1.visitEnd <= v2.visitStart
RETURN 
  p1.personName AS virus_spreader,
  v1.visitStart AS start_virus_spreading,
  p2.personName AS person_at_risk,
  l.locationName AS establishment,
  v2.visitStart AS start_visit_person_at_risk;


// Exercise 5
MATCH (p1:Person {healthStatus: 'Infected'})-[v1:VISITS_LOCATION]->(l:Location)<-[v2:VISITS_LOCATION]-(p2:Person {healthStatus: 'Healthy'})
WHERE (v1.visitStart < v2.visitStart < v1.visitEnd) OR (v2.visitStart < v1.visitStart < v2.visitEnd)
WITH p1, p2, l,
     {
       person_in_contact: p2.personName,
       establishment: l.locationName,
       start_date_overlap: CASE WHEN v1.visitStart > v2.visitStart THEN v1.visitStart ELSE v2.visitStart END,
       end_date_overlap: CASE WHEN v1.visitEnd < v2.visitEnd THEN v1.visitEnd ELSE v2.visitEnd END
     } AS contact
WITH p1, COLLECT(contact) AS contacts
RETURN p1.personName AS person_infected, contacts;


// Exercise 6
MATCH (p1:Person {healthStatus: 'Infected'})-[v1:VISITS_LOCATION]->(l:Location)<-[v2:VISITS_LOCATION]-(p2:Person {healthStatus: 'Healthy'})
WHERE (v1.visitStart < v2.visitStart < v1.visitEnd) OR (v2.visitStart < v1.visitStart < v2.visitEnd)
WITH p1, p2, l,
     {
       person_in_contact: p2.personName,
       establishment: l.locationName,
       start_date_overlap: CASE WHEN v1.visitStart > v2.visitStart THEN v1.visitStart ELSE v2.visitStart END,
       end_date_overlap: CASE WHEN v1.visitEnd < v2.visitEnd THEN v1.visitEnd ELSE v2.visitEnd END
     } AS contact
WITH p1, COLLECT(contact) AS contacts, COUNT(p2) AS num_healthy_contacts
RETURN p1.personName AS person_infected, num_healthy_contacts, contacts
ORDER BY num_healthy_contacts DESC;


// Exercise 7
MATCH (p:Person {healthStatus: 'Infected'})-[v:VISITS_LOCATION]->(l:Location)
WHERE  v.visitStart>= p.testResultTime
RETURN p.personName AS infected, v.visitStart AS date_visit_start, p.testResultTime AS date_positive_confirmed;


// Exercise 8 -- With apoc
MATCH (p1:Person {healthStatus: 'Infected'})-[v1:VISITS_LOCATION]->(l:Location)<-[v2:VISITS_LOCATION]-(p2:Person {healthStatus: 'Healthy'}) WITH p1, p2, l, v1, v2
apoc.coll.max([v1.visitStart.epockMillis, v2.visitStart.epock.Millis]) AS maxStart,
apoc.col.min([v1.visitEnd.epochMillis, v2.visitEnd.epockMillis]) AS minEnd
WHERE maxStart <= minEnd 
WITH p1.personName AS person_infected, l.locationName AS location, p2.personName AS person_healthy, toFloat(((minEnd-maxStart)*1.0)/3600000) AS time_in_contact_hours 
RETURN person_infected, location, person_healthy.round(10000*time_in_contact_hours)/10000 AS time_in_contact_hours_4_decimal
ORDER BY time_in_contact_hours_4_decimal DESC;

// Exercise 8 -- Without apoc
MATCH (i:Person)-[inf_date:VISITS_LOCATION]->(l:Location)<-[healthy_date:VISITS_LOCATION]-(h:Person)
WHERE i.healthStatus="Infected" AND
h.healthStatus="Healthy" AND
healthy_date.visitEnd>inf_date.visitStart AND healthy_date.visitStart<inf_date.visitEnd
WITH h.personName as Healthy_Person,
CASE
WHEN healthy_date.visitStart<=inf_date.visitStart THEN inf_date.visitStart
ELSE healthy_date.visitStart
END AS Started_Date,
CASE
WHEN healthy_date.visitEnd<=inf_date.visitEnd THEN healthy_date.visitEnd
ELSE inf_date.visitEnd
END as Ended_Date
RETURN Healthy_Person,round(toFloat(duration.inSeconds(datetime(Started_Date),datetime(Ended_Date)).minutes)/60,4) AS Hours_In_Between
ORDER BY Hours_In_Between DESC


// Exercise 9 -- With apoc
MATCH (p1:Person {healthStatus: 'Infected'})-[v1:VISITS_LOCATION]->(l:Location)<-[v2:VISITS_LOCATION]-(p2:Person {healthStatus: 'Healthy'}) WITH p1, p2, l, v1, v2
apoc.coll.max([v1.visitStart.epockMillis, v2.visitStart.epock.Millis]) AS maxStart,
apoc.col.min([v1.visitEnd.epochMillis, v2.visitEnd.epockMillis]) AS minEnd
WHERE maxStart <= minEnd 
WITH p2.personName AS person_healthy, toFloat(((minEnd-maxStart)*1.0)/3600000) AS time_in_contact_hours 
RETURN person_healthy, SUM(round(10000*time_in_contact_hours)/10000) AS time_total_exposition
ORDER BY time_total_exposition
LIMIT 5;

// Exercise 9 -- Without apoc
MATCH (i:Person)-[inf_date:VISITS_LOCATION]->()<-[healthy_date:VISITS_LOCATION]-(h:Person)
WHERE i.healthStatus="Infected" AND
h.healthStatus="Healthy" AND
healthy_date.visitEnd>inf_date.visitStart
AND healthy_date.visitStart<inf_date.visitEnd
WITH i.personName as Healthy_Person, CASE
WHEN healthy_date.visitStart<=inf_date.visitStart THEN inf_date.visitStart
ELSE healthy_date.visitStart
END AS Started_Date,
CASE
WHEN healthy_date.visitEnd<=inf_date.visitEnd THEN healthy_date.visitEnd
ELSE inf_date.visitEnd
END as Ended_Date
WITH *,collect(round(toFloat(duration.inSeconds(datetime(Started_Date),datetime(Ended_Date)).minutes)/60,4)) AS Hours_In_Between
UNWIND Hours_In_Between AS x
WITH  *,sum(x) as total_exposure_time
RETURN Healthy_Person, total_exposure_time
ORDER BY total_exposure_time DESC LIMIT 5

// Exercise 10
MATCH (p:Person {healthStatus: 'Infected'})-[v1:VISITS_LOCATION]->(l1:Location)
WITH COUNT(*) AS visits_establishment, l1
MATCH (v:Visit)-[:TO_ESTABLISHMENT]->(l2:Location)
WHERE l1.locationId = l2.locationId AND visits_establishment >= 1
RETURN l2.locationName AS location, visits_establishment AS num_total_visits, round((toFloat(visits_establishment)/toFloat(count(v.visitId)))*100,2) AS percent_visits_establishment
ORDER BY percent_visits_establishment;

