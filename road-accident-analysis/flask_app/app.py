from flask import Flask, render_template, jsonify, request
import mysql.connector
import mysql.connector.errors
import markdown
import os
from datetime import datetime

app = Flask(__name__)

# Database configuration
def get_db_connection():
    return mysql.connector.connect(
        host="localhost",
        user="root",
        password="Bunny@1625",
        database="DBMS"
    )

@app.route("/")
def home():
    try:
        db = get_db_connection()
        cursor = db.cursor()
        cursor.execute("SHOW TABLES")
        tables = cursor.fetchall()
        
        # Get table row counts (exclude warehouse tables)
        excluded_tables = ['dimdate', 'dimlocation', 'dimweather', 'factaccident']
        table_info = []
        for table in tables:
            table_name = table[0]
            if table_name.lower() not in excluded_tables:
                cursor.execute(f"SELECT COUNT(*) FROM {table_name}")
                count = cursor.fetchone()[0]
                table_info.append({
                    'name': table_name,
                    'count': count
                })
        
        cursor.close()
        db.close()
        
        return render_template("index.html", tables=table_info)
    except Exception as e:
        return render_template("index.html", tables=[], error=str(e))

@app.route("/normalization")
def normalization():
    try:
        md_path = os.path.join(os.path.dirname(__file__), '..', 'database', 'normalization', 'normalization_analysis.md')
        with open(md_path, 'r', encoding='utf-8') as f:
            md_content = f.read()
            html_content = markdown.markdown(md_content, extensions=['tables', 'fenced_code'])
        return render_template("normalization.html", content=html_content)
    except Exception as e:
        return render_template("normalization.html", content=f"Error loading content: {str(e)}")

@app.route("/er")
def er():
    try:
        mmd_path = os.path.join(os.path.dirname(__file__), '..', 'docs', 'er-diagrams', 'er_diagram.mmd')
        with open(mmd_path, 'r', encoding='utf-8') as f:
            diagram = f.read()
        return render_template("er.html", diagram=diagram)
    except Exception as e:
        return render_template("er.html", diagram=f"Error loading diagram: {str(e)}")

@app.route("/api/schema")
def api_schema():
    """API endpoint to get database schema information"""
    try:
        db = get_db_connection()
        cursor = db.cursor(dictionary=True)
        
        # Get all tables
        cursor.execute("SHOW TABLES")
        tables = cursor.fetchall()
        
        schema_info = []
        for table_row in tables:
            table_name = list(table_row.values())[0]
            
            # Get columns
            cursor.execute(f"DESCRIBE `{table_name}`")
            columns = cursor.fetchall()
            
            # Get foreign keys
            cursor.execute("""
                SELECT 
                    COLUMN_NAME,
                    REFERENCED_TABLE_NAME,
                    REFERENCED_COLUMN_NAME
                FROM INFORMATION_SCHEMA.KEY_COLUMN_USAGE
                WHERE TABLE_SCHEMA = %s
                AND TABLE_NAME = %s
                AND REFERENCED_TABLE_NAME IS NOT NULL
            """, ('DBMS', table_name))
            foreign_keys = cursor.fetchall()
            
            schema_info.append({
                'table_name': table_name,
                'columns': columns,
                'foreign_keys': foreign_keys
            })
        
        cursor.close()
        db.close()
        
        return jsonify(schema_info)
    except Exception as e:
        import traceback
        return jsonify({'error': str(e), 'traceback': traceback.format_exc()}), 500

@app.route("/api/accidents")
def api_accidents():
    """API endpoint to get accident data with relationships"""
    try:
        db = get_db_connection()
        cursor = db.cursor(dictionary=True)
        
        cursor.execute("""
            SELECT 
                a.accident_id,
                a.report_no,
                a.occurred_at,
                a.severity,
                a.collision_type,
                l.city,
                l.road_name,
                w.weather_desc,
                a.num_vehicles,
                a.num_injured,
                a.num_fatalities
            FROM Accident a
            LEFT JOIN Location l ON a.location_id = l.location_id
            LEFT JOIN Weather w ON a.weather_id = w.weather_id
            ORDER BY a.occurred_at DESC
            LIMIT 50
        """)
        accidents = cursor.fetchall()
        
        cursor.close()
        db.close()
        
        return jsonify(accidents)
    except Exception as e:
        return jsonify({'error': str(e)}), 500

# ============================================================
# DATA EXPLORER ROUTES
# ============================================================

@app.route("/data-explorer")
def data_explorer():
    """Render the Data Explorer page with filter options"""
    try:
        db = get_db_connection()
        cursor = db.cursor(dictionary=True)
        
        # Get distinct filter values
        cursor.execute("SELECT DISTINCT city FROM Location WHERE city IS NOT NULL ORDER BY city")
        cities = [row['city'] for row in cursor.fetchall()]
        
        cursor.execute("SELECT DISTINCT district FROM Location WHERE district IS NOT NULL ORDER BY district")
        districts = [row['district'] for row in cursor.fetchall()]
        
        cursor.execute("SELECT DISTINCT state FROM Location WHERE state IS NOT NULL ORDER BY state")
        states = [row['state'] for row in cursor.fetchall()]
        
        cursor.execute("SELECT DISTINCT severity FROM Accident WHERE severity IS NOT NULL ORDER BY severity")
        severities = [row['severity'] for row in cursor.fetchall()]
        
        cursor.execute("SELECT DISTINCT collision_type FROM Accident WHERE collision_type IS NOT NULL ORDER BY collision_type")
        collision_types = [row['collision_type'] for row in cursor.fetchall()]
        
        cursor.execute("SELECT DISTINCT vehicle_type FROM Vehicle WHERE vehicle_type IS NOT NULL ORDER BY vehicle_type")
        vehicle_types = [row['vehicle_type'] for row in cursor.fetchall()]
        
        cursor.execute("SELECT DISTINCT weather_desc FROM Weather WHERE weather_desc IS NOT NULL ORDER BY weather_desc")
        weather_conditions = [row['weather_desc'] for row in cursor.fetchall()]
        
        cursor.close()
        db.close()
        
        return render_template("data_explorer.html", 
                             cities=cities,
                             districts=districts,
                             states=states,
                             severities=severities,
                             collision_types=collision_types,
                             vehicle_types=vehicle_types,
                             weather_conditions=weather_conditions)
    except Exception as e:
        return render_template("data_explorer.html", error=str(e))

@app.route("/api/search-accidents", methods=["POST"])
def search_accidents():
    """Search accidents with filters and return results with generated SQL"""
    try:
        data = request.get_json()
        
        # Build query dynamically
        base_query = """
            SELECT 
                a.accident_id,
                a.report_no,
                a.occurred_at,
                a.severity,
                a.collision_type,
                a.road_condition,
                a.light_condition,
                a.alcohol_involved_flag,
                a.response_time_minutes,
                a.estimated_damage,
                a.num_vehicles,
                a.num_injured,
                a.num_fatalities,
                l.city,
                l.district,
                l.state,
                l.road_name,
                w.weather_desc,
                w.temp_c
            FROM Accident a
            LEFT JOIN Location l ON a.location_id = l.location_id
            LEFT JOIN Weather w ON a.weather_id = w.weather_id
            LEFT JOIN Vehicle v ON a.accident_id = v.accident_id
            WHERE 1=1
        """
        
        params = []
        conditions = []
        
        # Apply filters
        if data.get('city'):
            conditions.append("l.city = %s")
            params.append(data['city'])
        
        if data.get('district'):
            conditions.append("l.district = %s")
            params.append(data['district'])
        
        if data.get('state'):
            conditions.append("l.state = %s")
            params.append(data['state'])
        
        if data.get('severity'):
            conditions.append("a.severity = %s")
            params.append(data['severity'])
        
        if data.get('collision_type'):
            conditions.append("a.collision_type = %s")
            params.append(data['collision_type'])
        
        if data.get('vehicle_type'):
            conditions.append("v.vehicle_type = %s")
            params.append(data['vehicle_type'])
        
        if data.get('weather_condition'):
            conditions.append("w.weather_desc = %s")
            params.append(data['weather_condition'])
        
        if data.get('date_from'):
            conditions.append("a.occurred_at >= %s")
            params.append(data['date_from'])
        
        if data.get('date_to'):
            conditions.append("a.occurred_at <= %s")
            params.append(data['date_to'])
        
        # Build final query
        if conditions:
            base_query += " AND " + " AND ".join(conditions)
        
        base_query += " GROUP BY a.accident_id ORDER BY a.occurred_at DESC"
        
        # Generate display SQL (with placeholders replaced for display)
        display_sql = base_query
        for param in params:
            display_sql = display_sql.replace('%s', f"'{param}'", 1)
        
        # Execute query
        db = get_db_connection()
        cursor = db.cursor(dictionary=True)
        cursor.execute(base_query, params)
        results = cursor.fetchall()
        
        # Calculate analytics
        total_accidents = len(results)
        avg_injuries = sum(r['num_injured'] or 0 for r in results) / total_accidents if total_accidents > 0 else 0
        total_fatalities = sum(r['num_fatalities'] or 0 for r in results)
        total_damage = sum(r['estimated_damage'] or 0 for r in results)
        
        cursor.close()
        db.close()
        
        return jsonify({
            'success': True,
            'sql': display_sql,
            'results': results,
            'analytics': {
                'total_accidents': total_accidents,
                'avg_injuries': round(avg_injuries, 2),
                'total_fatalities': total_fatalities,
                'total_damage': round(total_damage, 2)
            }
        })
        
    except Exception as e:
        import traceback
        return jsonify({'success': False, 'error': str(e), 'traceback': traceback.format_exc()}), 500

@app.route("/api/accident/<int:accident_id>", methods=["GET"])
def get_accident(accident_id):
    """Get single accident details"""
    try:
        db = get_db_connection()
        cursor = db.cursor(dictionary=True)
        
        cursor.execute("""
            SELECT a.*, l.city, l.district, l.state, l.road_name, w.weather_desc
            FROM Accident a
            LEFT JOIN Location l ON a.location_id = l.location_id
            LEFT JOIN Weather w ON a.weather_id = w.weather_id
            WHERE a.accident_id = %s
        """, (accident_id,))
        
        accident = cursor.fetchone()
        
        if accident:
            # Get vehicles
            cursor.execute("SELECT * FROM Vehicle WHERE accident_id = %s", (accident_id,))
            accident['vehicles'] = cursor.fetchall()
            
            # Get persons
            cursor.execute("SELECT * FROM Person WHERE accident_id = %s", (accident_id,))
            accident['persons'] = cursor.fetchall()
        
        cursor.close()
        db.close()
        
        return jsonify({'success': True, 'data': accident})
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

@app.route("/api/accident", methods=["POST"])
def create_accident():
    """Create new accident record"""
    try:
        data = request.get_json()
        db = get_db_connection()
        cursor = db.cursor()
        
        # Insert location first
        cursor.execute("""
            INSERT INTO Location (latitude, longitude, road_name, city, district, state)
            VALUES (%s, %s, %s, %s, %s, %s)
        """, (data.get('latitude'), data.get('longitude'), data.get('road_name'),
              data.get('city'), data.get('district'), data.get('state')))
        
        location_id = cursor.lastrowid
        
        # Insert accident
        cursor.execute("""
            INSERT INTO Accident (report_no, occurred_at, location_id, severity, collision_type,
                                road_condition, light_condition, num_vehicles, num_injured, num_fatalities)
            VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
        """, (data.get('report_no'), data.get('occurred_at'), location_id,
              data.get('severity'), data.get('collision_type'), data.get('road_condition'),
              data.get('light_condition'), data.get('num_vehicles', 0),
              data.get('num_injured', 0), data.get('num_fatalities', 0)))
        
        accident_id = cursor.lastrowid
        db.commit()
        
        cursor.close()
        db.close()
        
        return jsonify({'success': True, 'accident_id': accident_id})
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

@app.route("/api/accident/<int:accident_id>", methods=["PUT"])
def update_accident(accident_id):
    """Update accident severity"""
    try:
        data = request.get_json()
        db = get_db_connection()
        cursor = db.cursor()
        
        update_fields = []
        params = []
        
        if 'severity' in data:
            update_fields.append("severity = %s")
            params.append(data['severity'])
        if 'collision_type' in data:
            update_fields.append("collision_type = %s")
            params.append(data['collision_type'])
        if 'road_condition' in data:
            update_fields.append("road_condition = %s")
            params.append(data['road_condition'])
        if 'num_injured' in data:
            update_fields.append("num_injured = %s")
            params.append(data['num_injured'])
        if 'num_fatalities' in data:
            update_fields.append("num_fatalities = %s")
            params.append(data['num_fatalities'])
        
        if update_fields:
            params.append(accident_id)
            query = f"UPDATE Accident SET {', '.join(update_fields)} WHERE accident_id = %s"
            cursor.execute(query, params)
            db.commit()
        
        cursor.close()
        db.close()
        
        return jsonify({'success': True})
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

@app.route("/api/accident/<int:accident_id>", methods=["DELETE"])
def delete_accident(accident_id):
    """Delete accident record"""
    try:
        db = get_db_connection()
        cursor = db.cursor()
        
        cursor.execute("DELETE FROM Person WHERE accident_id = %s", (accident_id,))
        cursor.execute("DELETE FROM Vehicle WHERE accident_id = %s", (accident_id,))
        cursor.execute("DELETE FROM Accident WHERE accident_id = %s", (accident_id,))
        
        db.commit()
        cursor.close()
        db.close()
        
        return jsonify({'success': True})
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

@app.route("/api/vehicle/<int:vehicle_id>", methods=["PUT"])
def update_vehicle(vehicle_id):
    """Update vehicle details"""
    try:
        data = request.get_json()
        db = get_db_connection()
        cursor = db.cursor()
        
        update_fields = []
        params = []
        
        if 'vehicle_type' in data:
            update_fields.append("vehicle_type = %s")
            params.append(data['vehicle_type'])
        if 'vehicle_make' in data:
            update_fields.append("vehicle_make = %s")
            params.append(data['vehicle_make'])
        if 'vehicle_model' in data:
            update_fields.append("vehicle_model = %s")
            params.append(data['vehicle_model'])
        if 'vehicle_year' in data:
            update_fields.append("vehicle_year = %s")
            params.append(data['vehicle_year'])
        
        if update_fields:
            params.append(vehicle_id)
            query = f"UPDATE Vehicle SET {', '.join(update_fields)} WHERE vehicle_id = %s"
            cursor.execute(query, params)
            db.commit()
        
        cursor.close()
        db.close()
        
        return jsonify({'success': True})
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

@app.route("/api/stats")
def get_stats():
    """Get dashboard statistics"""
    try:
        db = get_db_connection()
        cursor = db.cursor(dictionary=True)
        
        # Overall stats
        cursor.execute("""
            SELECT 
                COUNT(*) as total_accidents,
                SUM(num_injured) as total_injured,
                SUM(num_fatalities) as total_fatalities,
                AVG(estimated_damage) as avg_damage
            FROM Accident
        """)
        overall = cursor.fetchone()
        
        # By severity
        cursor.execute("""
            SELECT severity, COUNT(*) as count 
            FROM Accident 
            GROUP BY severity
        """)
        by_severity = cursor.fetchall()
        
        # By city (top 10)
        cursor.execute("""
            SELECT l.city, COUNT(*) as count 
            FROM Accident a
            JOIN Location l ON a.location_id = l.location_id
            GROUP BY l.city
            ORDER BY count DESC
            LIMIT 10
        """)
        by_city = cursor.fetchall()
        
        cursor.close()
        db.close()
        
        return jsonify({
            'success': True,
            'overall': overall,
            'by_severity': by_severity,
            'by_city': by_city
        })
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

# ============================================================
# SQL QUERY PLAYGROUND
# ============================================================

import re

def strip_sql_comments(query):
    """Remove SQL comments from query"""
    # Remove multi-line comments /* ... */
    query = re.sub(r'/\*.*?\*/', '', query, flags=re.DOTALL)
    # Remove single-line comments -- ...
    query = re.sub(r'--.*?$', '', query, flags=re.MULTILINE)
    return query

def split_sql_queries(query):
    """Split query string into individual SQL statements"""
    # Remove comments first
    clean_query = strip_sql_comments(query)
    
    # Split by semicolon, but handle empty strings
    queries = []
    for q in clean_query.split(';'):
        q = q.strip()
        if q:  # Only add non-empty queries
            queries.append(q)
    
    return queries

def is_query_safe(query):
    """Check if query is safe to execute"""
    query_lower = query.lower().strip()
    
    # Block dangerous commands
    dangerous_keywords = ['drop', 'truncate', 'alter', 'create database', 'create table']
    for keyword in dangerous_keywords:
        if keyword in query_lower:
            return False, f"Dangerous command '{keyword.upper()}' is not allowed"
    
    # Only allow specific query types
    allowed_prefixes = ('select', 'insert', 'update', 'delete')
    if not any(query_lower.startswith(prefix) for prefix in allowed_prefixes):
        return False, "Only SELECT, INSERT, UPDATE, DELETE queries are allowed"
    
    return True, None

@app.route("/sql-playground")
def sql_playground():
    """Render SQL Query Playground page"""
    return render_template("sql_playground.html")

@app.route("/api/execute-sql", methods=["POST"])
def execute_sql():
    """Execute SQL queries safely with comment support"""
    try:
        data = request.get_json()
        raw_query = data.get('query', '').strip()
        
        if not raw_query:
            return jsonify({'success': False, 'error': 'No query provided'}), 400
        
        # Split queries (handles comments automatically)
        queries = split_sql_queries(raw_query)
        
        if not queries:
            return jsonify({'success': False, 'error': 'No valid SQL statements found (all lines may be commented)'}), 400
        
        # Validate all queries first
        for i, query in enumerate(queries):
            is_safe, error_msg = is_query_safe(query)
            if not is_safe:
                return jsonify({
                    'success': False,
                    'error': f"Query {i+1}: {error_msg}",
                    'query': query
                }), 403
        
        db = get_db_connection()
        cursor = db.cursor(dictionary=True)
        
        results = []
        total_execution_time = 0
        
        for i, query in enumerate(queries):
            query_start = datetime.now()
            
            cursor.execute(query)
            query_lower = query.lower().strip()
            
            # Handle different query types
            if query_lower.startswith('select'):
                query_results = cursor.fetchall()
                row_count = len(query_results)
                columns = list(query_results[0].keys()) if query_results else []
            else:
                # For INSERT, UPDATE, DELETE
                db.commit()
                row_count = cursor.rowcount
                query_results = []
                columns = []
            
            query_end = datetime.now()
            execution_time = (query_end - query_start).total_seconds()
            total_execution_time += execution_time
            
            results.append({
                'query_number': i + 1,
                'query': query,
                'query_type': query_lower.split()[0].upper(),
                'results': query_results,
                'columns': columns,
                'row_count': row_count,
                'execution_time': f"{execution_time:.3f}s"
            })
        
        cursor.close()
        db.close()
        
        return jsonify({
            'success': True,
            'original_query': raw_query,
            'clean_query': ';\n'.join(queries),
            'query_count': len(queries),
            'results': results,
            'total_execution_time': f"{total_execution_time:.3f}s"
        })
        
    except mysql.connector.Error as e:
        return jsonify({
            'success': False,
            'error': f"MySQL Error {e.errno}: {e.msg}"
        }), 400
    except Exception as e:
        import traceback
        return jsonify({
            'success': False,
            'error': str(e),
            'traceback': traceback.format_exc()
        }), 500

# ============================================================
# ADDITIONAL INSERT API ROUTES
# ============================================================

@app.route("/api/vehicle", methods=["POST"])
def create_vehicle():
    """Create new vehicle record"""
    try:
        data = request.get_json()
        db = get_db_connection()
        cursor = db.cursor()
        
        cursor.execute("""
            INSERT INTO Vehicle (accident_id, vehicle_type, vehicle_make, vehicle_model, vehicle_year)
            VALUES (%s, %s, %s, %s, %s)
        """, (data.get('accident_id'), data.get('vehicle_type'), 
              data.get('vehicle_make'), data.get('vehicle_model'), data.get('vehicle_year')))
        
        vehicle_id = cursor.lastrowid
        db.commit()
        cursor.close()
        db.close()
        
        return jsonify({'success': True, 'vehicle_id': vehicle_id, 'rows_affected': 1})
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

@app.route("/api/person", methods=["POST"])
def create_person():
    """Create new person record"""
    try:
        data = request.get_json()
        db = get_db_connection()
        cursor = db.cursor()
        
        cursor.execute("""
            INSERT INTO Person (accident_id, role, age, sex, injury_severity)
            VALUES (%s, %s, %s, %s, %s)
        """, (data.get('accident_id'), data.get('role'), 
              data.get('age'), data.get('sex'), data.get('injury_severity')))
        
        person_id = cursor.lastrowid
        db.commit()
        cursor.close()
        db.close()
        
        return jsonify({'success': True, 'person_id': person_id, 'rows_affected': 1})
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

@app.route("/api/location", methods=["POST"])
def create_location():
    """Create new location record"""
    try:
        data = request.get_json()
        db = get_db_connection()
        cursor = db.cursor()
        
        cursor.execute("""
            INSERT INTO Location (latitude, longitude, road_name, city, district, state, postal_code)
            VALUES (%s, %s, %s, %s, %s, %s, %s)
        """, (data.get('latitude'), data.get('longitude'), data.get('road_name'),
              data.get('city'), data.get('district'), data.get('state'), data.get('postal_code')))
        
        location_id = cursor.lastrowid
        db.commit()
        cursor.close()
        db.close()
        
        return jsonify({'success': True, 'location_id': location_id, 'rows_affected': 1})
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

@app.route("/api/weather", methods=["POST"])
def create_weather():
    """Create new weather record"""
    try:
        data = request.get_json()
        db = get_db_connection()
        cursor = db.cursor()
        
        cursor.execute("""
            INSERT INTO Weather (observed_at, latitude, longitude, temp_c, precipitation_mm, 
                               visibility_m, wind_speed_mps, weather_desc)
            VALUES (%s, %s, %s, %s, %s, %s, %s, %s)
        """, (data.get('observed_at'), data.get('latitude'), data.get('longitude'),
              data.get('temp_c'), data.get('precipitation_mm'), data.get('visibility_m'),
              data.get('wind_speed_mps'), data.get('weather_desc')))
        
        weather_id = cursor.lastrowid
        db.commit()
        cursor.close()
        db.close()
        
        return jsonify({'success': True, 'weather_id': weather_id, 'rows_affected': 1})
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

# ============================================================
# GET REFERENCE DATA FOR FORMS
# ============================================================

@app.route("/api/accidents-list")
def get_accidents_list():
    """Get list of accidents for dropdowns"""
    try:
        db = get_db_connection()
        cursor = db.cursor(dictionary=True)
        cursor.execute("SELECT accident_id, report_no FROM Accident ORDER BY accident_id DESC")
        accidents = cursor.fetchall()
        cursor.close()
        db.close()
        return jsonify({'success': True, 'accidents': accidents})
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

@app.route("/api/locations-list")
def get_locations_list():
    """Get list of locations for dropdowns"""
    try:
        db = get_db_connection()
        cursor = db.cursor(dictionary=True)
        cursor.execute("SELECT location_id, city, road_name FROM Location ORDER BY city")
        locations = cursor.fetchall()
        cursor.close()
        db.close()
        return jsonify({'success': True, 'locations': locations})
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

@app.route("/api/weather-list")
def get_weather_list():
    """Get list of weather records for dropdowns"""
    try:
        db = get_db_connection()
        cursor = db.cursor(dictionary=True)
        cursor.execute("SELECT weather_id, weather_desc, observed_at FROM Weather ORDER BY observed_at DESC")
        weather = cursor.fetchall()
        cursor.close()
        db.close()
        return jsonify({'success': True, 'weather': weather})
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

# ============================================================
# ADVANCED DBMS MODULES
# ============================================================

# 1. STORAGE AND INDEXING MODULE
@app.route("/indexing")
def indexing_analysis():
    """Render Indexing Analysis page"""
    try:
        db = get_db_connection()
        cursor = db.cursor(dictionary=True)
        
        # Get existing indexes
        cursor.execute("""
            SELECT 
                INDEX_NAME,
                TABLE_NAME,
                COLUMN_NAME
            FROM INFORMATION_SCHEMA.STATISTICS
            WHERE TABLE_SCHEMA = 'DBMS'
            AND INDEX_NAME != 'PRIMARY'
            ORDER BY TABLE_NAME, INDEX_NAME
        """)
        indexes = cursor.fetchall()
        
        cursor.close()
        db.close()
        
        return render_template("indexing.html", indexes=indexes)
    except Exception as e:
        return render_template("indexing.html", indexes=[], error=str(e))

@app.route("/api/create-index", methods=["POST"])
def create_index():
    """Create a new index"""
    try:
        data = request.get_json()
        index_name = data.get('index_name')
        table_name = data.get('table_name')
        column_name = data.get('column_name')
        
        db = get_db_connection()
        cursor = db.cursor()
        
        cursor.execute(f"CREATE INDEX {index_name} ON {table_name}({column_name})")
        db.commit()
        cursor.close()
        db.close()
        
        return jsonify({'success': True, 'message': f'Index {index_name} created successfully'})
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

@app.route("/api/performance-test", methods=["POST"])
def performance_test():
    """Test query performance with/without index"""
    try:
        data = request.get_json()
        query = data.get('query')
        
        db = get_db_connection()
        cursor = db.cursor(dictionary=True)
        
        import time
        start_time = time.time()
        cursor.execute(query)
        results = cursor.fetchall()
        execution_time = (time.time() - start_time) * 1000  # Convert to ms
        
        row_count = len(results)
        
        cursor.close()
        db.close()
        
        return jsonify({
            'success': True,
            'execution_time': round(execution_time, 3),
            'row_count': row_count,
            'query': query
        })
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

# 2. TRANSACTION MANAGEMENT MODULE
@app.route("/transactions")
def transactions_demo():
    """Render Transaction Management page"""
    return render_template("transactions.html")

@app.route("/api/transaction", methods=["POST"])
def execute_transaction():
    """Execute transaction operations"""
    try:
        data = request.get_json()
        operation = data.get('operation')  # start, commit, rollback
        queries = data.get('queries', [])
        
        db = get_db_connection()
        cursor = db.cursor(dictionary=True)
        
        results = []
        
        if operation == 'start':
            cursor.execute("START TRANSACTION")
            results.append({'status': 'Transaction started'})
            
        elif operation == 'commit':
            for query in queries:
                cursor.execute(query)
            db.commit()
            results.append({'status': 'Transaction committed', 'rows_affected': cursor.rowcount})
            
        elif operation == 'rollback':
            db.rollback()
            results.append({'status': 'Transaction rolled back'})
            
        cursor.close()
        db.close()
        
        return jsonify({'success': True, 'results': results})
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

# 3. CONCURRENCY CONTROL MODULE
@app.route("/concurrency")
def concurrency_demo():
    """Render Concurrency Control page"""
    return render_template("concurrency.html")

@app.route("/api/simulate-concurrency", methods=["POST"])
def simulate_concurrency():
    """Simulate concurrent transactions"""
    try:
        data = request.get_json()
        # This is a simulation - in real scenario would use threading
        return jsonify({
            'success': True,
            'message': 'Concurrency simulation completed',
            'explanation': 'Lock-based concurrency control prevents conflicts by locking records during transactions'
        })
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

# 4. DATA WAREHOUSE MODULE
@app.route("/data-warehouse")
def data_warehouse():
    """Render Data Warehouse page"""
    try:
        db = get_db_connection()
        cursor = db.cursor(dictionary=True)
        
        # Check if star schema tables exist
        cursor.execute("""
            SELECT TABLE_NAME 
            FROM INFORMATION_SCHEMA.TABLES 
            WHERE TABLE_SCHEMA = 'DBMS' 
            AND TABLE_NAME LIKE 'Dim%' OR TABLE_NAME LIKE 'Fact%'
        """)
        warehouse_tables = cursor.fetchall()
        
        cursor.close()
        db.close()
        
        return render_template("data_warehouse.html", warehouse_tables=warehouse_tables)
    except Exception as e:
        return render_template("data_warehouse.html", warehouse_tables=[], error=str(e))

@app.route("/api/create-star-schema", methods=["POST"])
def create_star_schema():
    """Create star schema for data warehouse"""
    try:
        db = get_db_connection()
        cursor = db.cursor()
        
        # Create dimension tables
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS DimLocation (
                location_key INT PRIMARY KEY AUTO_INCREMENT,
                location_id INT,
                city VARCHAR(50),
                district VARCHAR(50),
                state VARCHAR(50),
                region VARCHAR(50)
            )
        """)
        
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS DimWeather (
                weather_key INT PRIMARY KEY AUTO_INCREMENT,
                weather_id INT,
                weather_desc VARCHAR(50),
                temp_range VARCHAR(20),
                weather_category VARCHAR(30)
            )
        """)
        
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS DimDate (
                date_key INT PRIMARY KEY AUTO_INCREMENT,
                full_date DATE,
                year INT,
                month INT,
                day INT,
                quarter INT,
                day_of_week VARCHAR(10)
            )
        """)
        
        # Create fact table
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS FactAccident (
                fact_id INT PRIMARY KEY AUTO_INCREMENT,
                accident_id INT,
                location_key INT,
                weather_key INT,
                date_key INT,
                num_vehicles INT,
                num_injured INT,
                num_fatalities INT,
                estimated_damage DECIMAL(12,2),
                FOREIGN KEY (location_key) REFERENCES DimLocation(location_key),
                FOREIGN KEY (weather_key) REFERENCES DimWeather(weather_key),
                FOREIGN KEY (date_key) REFERENCES DimDate(date_key)
            )
        """)
        
        db.commit()
        cursor.close()
        db.close()
        
        return jsonify({'success': True, 'message': 'Star schema created successfully'})
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

@app.route("/api/olap/roll-up")
def olap_roll_up():
    """OLAP Roll-up operation"""
    try:
        db = get_db_connection()
        cursor = db.cursor(dictionary=True)
        
        cursor.execute("""
            SELECT state, COUNT(*) as accidents
            FROM Accident a
            JOIN Location l ON a.location_id = l.location_id
            GROUP BY state
            ORDER BY accidents DESC
        """)
        results = cursor.fetchall()
        
        cursor.close()
        db.close()
        
        return jsonify({'success': True, 'operation': 'Roll-up', 'results': results})
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

@app.route("/api/olap/drill-down")
def olap_drill_down():
    """OLAP Drill-down operation"""
    try:
        db = get_db_connection()
        cursor = db.cursor(dictionary=True)
        
        cursor.execute("""
            SELECT state, city, COUNT(*) as accidents
            FROM Accident a
            JOIN Location l ON a.location_id = l.location_id
            GROUP BY state, city
            ORDER BY state, accidents DESC
        """)
        results = cursor.fetchall()
        
        cursor.close()
        db.close()
        
        return jsonify({'success': True, 'operation': 'Drill-down', 'results': results})
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

@app.route("/api/olap/slice", methods=["POST"])
def olap_slice():
    """OLAP Slice operation"""
    try:
        data = request.get_json()
        severity = data.get('severity', 'Fatal')
        
        db = get_db_connection()
        cursor = db.cursor(dictionary=True)
        
        cursor.execute("""
            SELECT a.*, l.city, l.state
            FROM Accident a
            JOIN Location l ON a.location_id = l.location_id
            WHERE a.severity = %s
        """, (severity,))
        results = cursor.fetchall()
        
        cursor.close()
        db.close()
        
        return jsonify({'success': True, 'operation': 'Slice', 'dimension': 'severity', 'value': severity, 'results': results})
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

@app.route("/api/olap/pivot")
def olap_pivot():
    """OLAP Pivot operation"""
    try:
        db = get_db_connection()
        cursor = db.cursor(dictionary=True)
        
        cursor.execute("""
            SELECT 
                l.city,
                SUM(CASE WHEN a.severity = 'Fatal' THEN 1 ELSE 0 END) as Fatal,
                SUM(CASE WHEN a.severity = 'Serious' THEN 1 ELSE 0 END) as Serious,
                SUM(CASE WHEN a.severity = 'Minor' THEN 1 ELSE 0 END) as Minor
            FROM Accident a
            JOIN Location l ON a.location_id = l.location_id
            GROUP BY l.city
            ORDER BY Fatal DESC, Serious DESC
            LIMIT 10
        """)
        results = cursor.fetchall()
        
        cursor.close()
        db.close()
        
        return jsonify({'success': True, 'operation': 'Pivot', 'results': results})
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

if __name__ == "__main__":
    print("Starting Road Accident Analysis Dashboard...")
    print("Access the application at: http://127.0.0.1:5000")
    app.run(debug=True)
