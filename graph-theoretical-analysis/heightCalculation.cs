/* --------------heightCalculation.cs ----------------
 *
 *   script written by:  Jasmin L. Walter
 *   e‑mail:            jawalter@uni-osnabrueck.de
 *
 *   Purpose
 *   -------
 *   • Walk through the entire Unity scene, collect geometric information for every root‑level GameObject that
 *     contains colliders or renderers.
 *   • Compute a comprehensive set of metrics for each object:
 *       – Axis‑Aligned Bounding Box (AABB) in world space.
 *       – Oriented Bounding Box (OBB) derived from mesh vertices.
 *       – Minimum / maximum Y‑coordinate of all mesh vertices.
 *       – Approximate ground height under the object (ray‑cast from the four top‑corners of the AABB).
 *       – Height above ground (maxVertexY – groundY).
 *       – Inflation factor (ratio of AABB horizontal size to OBB horizontal size).
 *       – Transform data (world / local position, rotation, scale, lossyScale).
 *   • Export the collected data to a CSV file that can later be used in MATLAB/Python pipelines
 *     (e.g., the `buildingHeightCalc_WB.m` script).
 *
 *   Usage
 *   -----
 *   1. Attach this script to any GameObject in the Unity scene (commonly an empty “Manager” object).
 *   2. Edit the **Export path** inside the `Export` method (currently `string path = "D:/Jasmin/UnityProjects";`).
 *      – Provide a full file name ending with “.csv”, e.g.  
 *        `string path = Application.dataPath + "/FULL_scene_audit_with_ground.csv";`
 *   3. Press **Play** in the Unity editor.  When `Start()` finishes a CSV file is written
 *      to the specified location and a message is printed to the Console.
 *
 *   Inputs (runtime)
 *   -----------------
 *   • All **active** Colliders in the scene – used to build the world‑space AABB.
 *   • All **active** Renderers – also contribute to the AABB (in case a mesh has no collider).
 *   • MeshFilters of each root object – required for OBB size, vertex‑wise min/max Y
 *     and for the ground‑approximation ray‑casts.
 *
 *   Outputs (written to disk)
 *   -------------------------
 *   A CSV file with the following columns (one line per root GameObject):
 *
 *   | Column                               | Description                                               |
 *   |--------------------------------------|-----------------------------------------------------------|
 *   | Name                                 | GameObject name (final collider name)                     |
 *   | WorldPosX, WorldPosY, WorldPosZ      | World‑space position of the root                          |
 *   | LocalPosX, LocalPosY, LocalPosZ      | Local (parent‑relative) position                          |
 *   | RotX, RotY, RotZ                     | Euler rotation (degrees)                                   |
 *   | LocalScaleX, LocalScaleY, LocalScaleZ| Local scale                                                |
 *   | LosssyScaleX, LosssyScaleY, LosssyScaleZ| Global scale after hierarchy is applied                |
 *   | AABB_X, AABB_Y, AABB_Z               | Size of the Axis‑Aligned Bounding Box                      |
 *   | OBB_X, OBB_Y, OBB_Z                  | Size of the Oriented Bounding Box (computed from vertices)|
 *   | MinVertexY, MaxVertexY               | Lowest / highest mesh vertex (world Y)                     |
 *   | MaxHorizontal_AABB, MaxHorizontal_OBB| Larger horizontal dimension (X or Z) of AABB / OBB        |
 *   | InflationFactor                      | Ratio `max(AABB horizontal) / max(OBB horizontal)`        |
 *   | GroundY                               | Approximate ground height (ray‑cast result)                |
 *   | HeightAboveGround                     | `MaxVertexY - GroundY` (NaN if ground could not be found) |
 *
 *   License
 *   -------
 *   GNU General Public License v3.0 (GPL‑3.0) – see the LICENSE file in the repository.
 *
 *   -------------------------------------------------------------------------------------------------------------
 */

using System.Collections;
using System.Collections.Generic;
using UnityEngine;
using System.IO;

public class heightCalculation : MonoBehaviour
{


    class ObjectRecord
    {
        public Bounds worldBounds;
        public bool hasBounds = false;

        public Vector3 obbSize = Vector3.zero;

        public Vector3 localPosition;
        public Vector3 worldPosition;
        public Vector3 localScale;
        public Vector3 lossyScale;
        public Vector3 rotationEuler;

        public float inflationFactor = 1f;

        public float minVertexY = float.MaxValue;
        public float maxVertexY = float.MinValue;

        public float groundY = float.NaN; // Approximate ground
        public float heightAboveGround = float.NaN;
    }

    void Start()
    {
        var records = new Dictionary<GameObject, ObjectRecord>();

	Collider[] colliders = FindObjectsOfType<Collider>();
	Renderer[] renderers = FindObjectsOfType<Renderer>();

        // --- 1. Aggregate world AABB from colliders ---
        foreach (var col in colliders)
        {
            if (!col.enabled || !col.gameObject.activeInHierarchy)
                continue;

            var root = col.transform.root.gameObject;

            if (!records.ContainsKey(root))
                records[root] = new ObjectRecord();

            AddBounds(records[root], col.bounds);
        }

        // --- 2. Add renderer bounds ---
        foreach (var rend in renderers)
        {
            if (!rend.enabled || !rend.gameObject.activeInHierarchy)
                continue;

            var root = rend.transform.root.gameObject;

            if (!records.ContainsKey(root))
                records[root] = new ObjectRecord();

            AddBounds(records[root], rend.bounds);
        }

        // --- 3. Compute extra data ---
        foreach (var kvp in records)
        {
            var obj = kvp.Key;
            var rec = kvp.Value;

            Transform t = obj.transform;

            rec.localPosition = t.localPosition;
            rec.worldPosition = t.position;
            rec.localScale = t.localScale;
            rec.lossyScale = t.lossyScale;
            rec.rotationEuler = t.rotation.eulerAngles;

            // OBB and vertex min/max
            ComputeOBBAndVertices(obj, rec);

            // Inflation factor
            rec.inflationFactor = ComputeInflation(rec);

            // Approximate ground
            rec.groundY = ApproximateGroundY(rec, obj);
            if (!float.IsNaN(rec.groundY))
                rec.heightAboveGround = rec.maxVertexY - rec.groundY;
        }

        // --- 4. Export ---
        Export(records);
    }

    void AddBounds(ObjectRecord rec, Bounds b)
    {
        if (!rec.hasBounds)
        {
            rec.worldBounds = b;
            rec.hasBounds = true;
        }
        else
        {
            rec.worldBounds.Encapsulate(b);
        }
    }

    void ComputeOBBAndVertices(GameObject obj, ObjectRecord rec)
    {
        var filters = obj.GetComponentsInChildren<MeshFilter>();
        if (filters.Length == 0)
        {
            rec.obbSize = Vector3.zero;
            rec.minVertexY = rec.worldBounds.min.y;
            rec.maxVertexY = rec.worldBounds.max.y;
            return;
        }

        Vector3 min = new Vector3(float.MaxValue, float.MaxValue, float.MaxValue);
        Vector3 max = new Vector3(float.MinValue, float.MinValue, float.MinValue);

        float minY = float.MaxValue;
        float maxY = float.MinValue;

        foreach (var mf in filters)
        {
            if (mf.sharedMesh == null) continue;

            foreach (var v in mf.sharedMesh.vertices)
            {
                Vector3 world = mf.transform.TransformPoint(v);

                minY = Mathf.Min(minY, world.y);
                maxY = Mathf.Max(maxY, world.y);

                // Project into root local space to compute OBB size
                Vector3 local = obj.transform.InverseTransformPoint(world);
                min = Vector3.Min(min, local);
                max = Vector3.Max(max, local);
            }
        }

        rec.obbSize = max - min;
        rec.minVertexY = minY;
        rec.maxVertexY = maxY;
    }

    float ComputeInflation(ObjectRecord rec)
    {
        float worldHorizontal = Mathf.Max(rec.worldBounds.size.x, rec.worldBounds.size.z);
        float obbHorizontal = Mathf.Max(rec.obbSize.x, rec.obbSize.z);

        if (obbHorizontal < 0.0001f) return 1f;

        return worldHorizontal / obbHorizontal;
    }

    float ApproximateGroundY(ObjectRecord rec, GameObject obj)
    {
        // Raycast downward from 4 corners of world AABB
        Vector3 min = rec.worldBounds.min;
        Vector3 max = rec.worldBounds.max;

        Vector3[] corners = new Vector3[4];
        corners[0] = new Vector3(min.x, max.y + 1f, min.z);
        corners[1] = new Vector3(min.x, max.y + 1f, max.z);
        corners[2] = new Vector3(max.x, max.y + 1f, min.z);
        corners[3] = new Vector3(max.x, max.y + 1f, max.z);

        float lowestHit = float.MaxValue;
        bool hitSomething = false;

        foreach (var c in corners)
        {
            if (Physics.Raycast(c, Vector3.down, out RaycastHit hit, 100f))
            {
                lowestHit = Mathf.Min(lowestHit, hit.point.y);
                hitSomething = true;
            }
        }

        return hitSomething ? lowestHit : float.NaN;
    }

    void Export(Dictionary<GameObject, ObjectRecord> records)
    {
        // string path = Application.dataPath + "/FULL_scene_audit_with_ground.csv";
	string path = "D:/Jasmin/UnityProjects";

        using (StreamWriter writer = new StreamWriter(path))
        {
            writer.WriteLine(
                "Name," +
                "WorldPosX,WorldPosY,WorldPosZ," +
                "LocalPosX,LocalPosY,LocalPosZ," +
                "RotX,RotY,RotZ," +
                "LocalScaleX,LocalScaleY,LocalScaleZ," +
                "LossyScaleX,LossyScaleY,LossyScaleZ," +
                "AABB_X,AABB_Y,AABB_Z," +
                "OBB_X,OBB_Y,OBB_Z," +
                "MinVertexY,MaxVertexY," +
                "MaxHorizontal_AABB,MaxHorizontal_OBB," +
                "InflationFactor," +
                "GroundY,HeightAboveGround"
            );

            foreach (var kvp in records)
            {
                var obj = kvp.Key;
                var r = kvp.Value;

                float maxAABB = Mathf.Max(r.worldBounds.size.x, r.worldBounds.size.z);
                float maxOBB = Mathf.Max(r.obbSize.x, r.obbSize.z);

                writer.WriteLine(
                    $"{obj.name}," +
                    $"{r.worldPosition.x},{r.worldPosition.y},{r.worldPosition.z}," +
                    $"{r.localPosition.x},{r.localPosition.y},{r.localPosition.z}," +
                    $"{r.rotationEuler.x},{r.rotationEuler.y},{r.rotationEuler.z}," +
                    $"{r.localScale.x},{r.localScale.y},{r.localScale.z}," +
                    $"{r.lossyScale.x},{r.lossyScale.y},{r.lossyScale.z}," +
                    $"{r.worldBounds.size.x},{r.worldBounds.size.y},{r.worldBounds.size.z}," +
                    $"{r.obbSize.x},{r.obbSize.y},{r.obbSize.z}," +
                    $"{r.minVertexY},{r.maxVertexY}," +
                    $"{maxAABB},{maxOBB}," +
                    $"{r.inflationFactor}," +
                    $"{r.groundY},{r.heightAboveGround}"
                );
            }
        }

        Debug.Log("Full audit with ground exported: " + path);
    }

}
