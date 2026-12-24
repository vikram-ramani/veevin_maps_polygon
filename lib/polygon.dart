import 'dart:math';

import 'package:veevin_maps_polygon/pol_bound_seg.dart';
import 'package:veevin_maps_polygon/pol_edge.dart';
import 'package:veevin_maps_polygon/pol_int_point.dart';
import 'package:veevin_maps_polygon/pol_point.dart';

class VPolygon {
  double precision = 0.000000001;
  bool printDebug = false;
  List<VPolPoint> points = [];
  List<({double lat, double lng})> pointsLatLng = [];

  VPolygon({double myPrecision = 0.000000001}) {
    setPrecision(myPrecision);
  }

  VPolygon.fromLatLngRec(
    List<({double lat, double lng})> pointsLatLngNew, {
    double myPrecision = 0.000000001,
  }) {
    setPrecision(myPrecision);
    pointsLatLng = pointsLatLngNew;
    bool isClockwise = !checkAntiClockwise();
    latLngToPoints(isClockwise);
  }

  VPolygon.getPolFromBoundSegList(
    List<VPolBoundSeg> segs, {
    double myPrecision = 0.000000001,
  }) {
    setPrecision(myPrecision);
    for (var seg in segs) {
      pointsLatLng.add((lat: seg.start.lat, lng: seg.start.lng));
    }
    bool isClockwise = !checkAntiClockwise();
    latLngToPoints(isClockwise);
  }

  VPolygon.fromLatLngRecLoad(
    List<({double lat, double lng})> pointsLatLngNew, {
    double myPrecision = 0.000000001,
  }) {
    setPrecision(myPrecision);
    loadPolygon(pointsLatLngNew);
  }

  void setPrecision(double myPrecision) {
    precision = myPrecision;
  }

  void loadPolygon(List<({double lat, double lng})> pointsLatLngNew) {
    pointsLatLng = pointsLatLngNew;
    bool isClockwise = !checkAntiClockwise();
    latLngToPoints(isClockwise);
    populateEdges();
  }

  void getPolygonLatLng() {
    pointsLatLng.clear();
    for (var point in points) {
      pointsLatLng.add((lat: point.lat, lng: point.lng));
    }
  }

  bool checkAntiClockwise() {
    if (pointsLatLng.isEmpty) return false;

    double sum = 0.0;
    for (int i = 0; i < pointsLatLng.length; i++) {
      final current = pointsLatLng[i];
      final next = pointsLatLng[(i + 1) % pointsLatLng.length];
      sum += (next.lng - current.lng) * (next.lat + current.lat);
    }
    return sum > 0;
  }

  void latLngToPoints(bool isClockwise) {
    points.clear();
    if (isClockwise) {
      pointsLatLng = pointsLatLng.reversed.toList();
    }
    for (var latLng in pointsLatLng) {
      final point = VPolPoint();
      point.lat = latLng.lat;
      point.lng = latLng.lng;
      points.add(point);
    }
  }

  void populateEdges() {
    if (points.isEmpty) return;

    for (int i = 0; i < points.length; i++) {
      final current = points[i];
      final next = points[(i + 1) % points.length];
      final prev = points[(i - 1 + points.length) % points.length];
      VPolEdge prevEdge = VPolEdge();
      VPolEdge nextEdge = VPolEdge();
      prevEdge.start = prev;
      prevEdge.end = current;
      nextEdge.start = current;
      nextEdge.end = next;
      current.prev = prevEdge;
      current.next = nextEdge;
    }
  }

  // return value ==-1 point is outside the polygon
  // return value == 0 point in on the polygon edge
  // return value == 1 point is inside the polygone edge
  int isPointInsideOrOnEdgePolygonVV(({double lat, double lng}) point) {
    List<({double lat, double lng})> polygon = pointsLatLng;
    int rayInterCounter = 0;
    for (int i = 0; i < polygon.length; i++) {
      var currentPoint = polygon[i];
      var nextPoint = polygon[(i + 1) % polygon.length];

      if ((point.lng >= currentPoint.lng && point.lng <= nextPoint.lng) ||
          (point.lng <= currentPoint.lng && point.lng >= nextPoint.lng)) {
        if (point.lat <= max(nextPoint.lat, currentPoint.lat)) {
          ({double lat, double lng}) rightSidePoint = (
            lat: point.lat + 10.0,
            lng: point.lng,
          );
          try {
            var rightInterectionPoint = VPolIntPoint.getIntersectionPointLatLng(
              point,
              rightSidePoint,
              currentPoint,
              nextPoint,
            );

            double latDiff = rightInterectionPoint.lat - point.lat;
            if (latDiff > precision) {
              // tests passed with latdiff.abs() also
              rayInterCounter++;
            } else if (latDiff.abs() <= precision) {
              return 0;
            }
          } catch (e) {
            if (point.lat >= min(nextPoint.lat, currentPoint.lat)) {
              return 0;
            }
          }
        }
      }
    }
    if (rayInterCounter % 2 ==
        1) // Check if the point is on the edge of the polygon
    {
      return 1;
    }

    return -1;
  }

  static int isPointInsidePolygonEdge(
    ({double lat, double lng}) point,
    ({double lat, double lng}) edgeStart1,
    ({double lat, double lng}) edgeEnd1, {
    double myPrecision = 0.000000001,
  }) {
    var (x1, y1) = (edgeStart1.lat, edgeStart1.lng);
    var (x2, y2) = (edgeEnd1.lat, edgeEnd1.lng);
    var (xp, yp) = (point.lat, point.lng);
    double edgXDiff = x2 - x1;
    double edgYDiff = y2 - y1;
    if (edgXDiff.abs() < myPrecision) {
      // Vertical line case
      double pointXDiff = xp - x1;
      //double pointYDiff = yp - y1;
      if (pointXDiff.abs() < myPrecision) {
        if ((y1 <= yp && yp <= y2) || (y2 <= yp && yp <= y1)) {
          return 0; // Point is on the edge
        }
        return 2; // Point is outside the polygon
      } else if ((pointXDiff > 0 && edgYDiff > 0) ||
          (pointXDiff < 0 && edgYDiff < 0)) {
        return -1; // Point is outside the polygon
      }
      return 1; // Point is inside the polygon
    }
    double mSlope = (y2 - y1) / edgXDiff;
    double cIntercept = y1 - mSlope * x1;
    double yOnLine = mSlope * xp + cIntercept;
    double yDiff = yp - yOnLine;
    if (yDiff.abs() < myPrecision) {
      if ((x1 <= xp && xp <= x2) || (x2 <= xp && xp <= x1)) {
        return 0; // Point is inside the polygon
      }
      return 2; // Point is outside the polygon
    } else if ((yDiff > 0 && edgXDiff > 0) || (yDiff < 0 && edgXDiff < 0)) {
      return 1;
    }
    return -1;
  }

  static ({double latmin, double latmax, double lngmin, double lngmax})
  getPolygonBounds(List<({double lat, double lng})> polygon) {
    double latmin = double.infinity;
    double latmax = double.negativeInfinity;
    double lngmin = double.infinity;
    double lngmax = double.negativeInfinity;
    for (var point in polygon) {
      if (point.lat < latmin) latmin = point.lat;
      if (point.lat > latmax) latmax = point.lat;
      if (point.lng < lngmin) lngmin = point.lng;
      if (point.lng > lngmax) lngmax = point.lng;
    }
    return (latmin: latmin, latmax: latmax, lngmin: lngmin, lngmax: lngmax);
  }

  static bool doPolygonsIntersectExact(
    List<({double lat, double lng})> polygon1,
    List<({double lat, double lng})> polygon2, {
    double myPrecision = 0.000000001,
  }) {
    final polygonToCheck = VPolygon.fromLatLngRec(
      polygon2,
      myPrecision: myPrecision,
    );
    for (var point in polygon1) {
      if (polygonToCheck.isPointInsideOrOnEdgePolygonVV(point) == 0 ||
          polygonToCheck.isPointInsideOrOnEdgePolygonVV(point) == 1) {
        return true;
      }
    }
    return false;
  }

  static bool doPolygonsIntersectWithBounds(
    List<({double lat, double lng})> polygon1,
    List<({double lat, double lng})> polygon2,
  ) {
    var bounds1 = getPolygonBounds(polygon1);
    var bounds2 = getPolygonBounds(polygon2);

    return !(bounds1.latmax < bounds2.latmin ||
        bounds1.latmin > bounds2.latmax ||
        bounds1.lngmax < bounds2.lngmin ||
        bounds1.lngmin > bounds2.lngmax);
  }

  //Fast and exact polygon intersection check. First checks bounding boxes, then checks exact intersection.
  static bool doPolygonsIntersectExactFast(
    List<({double lat, double lng})> polygon1,
    List<({double lat, double lng})> polygon2, {
    double myPrecision = 0.000000001,
  }) {
    if (!doPolygonsIntersectWithBounds(polygon1, polygon2)) {
      return false;
    }
    return doPolygonsIntersectExact(
      polygon1,
      polygon2,
      myPrecision: myPrecision,
    );
  }

  bool containsSegment(VPolBoundSeg seg) {
    for (int i = 0; i < points.length; i++) {
      final polySeg = VPolBoundSeg(
        points[i],
        points[(i + 1) >= points.length ? 0 : i + 1],
      );
      if (seg.isSameSeg(polySeg)) {
        return true;
      }
    }
    return false;
  }

  bool containsSegmentInsideEdge(VPolBoundSeg seg) {
    for (int i = 0; i < points.length; i++) {
      var pointStart = points[i];
      var pointEnd = points[(i + 1) >= points.length ? 0 : i + 1];

      int val1 = isPointInsidePolygonEdge(
        (lat: seg.start.lat, lng: seg.start.lng),
        (lat: pointStart.lat, lng: pointStart.lng),
        (lat: pointEnd.lat, lng: pointEnd.lng),
      );
      int val2 = isPointInsidePolygonEdge(
        (lat: seg.end.lat, lng: seg.end.lng),
        (lat: pointStart.lat, lng: pointStart.lng),
        (lat: pointEnd.lat, lng: pointEnd.lng),
      );
      if (val1 == 0 && val2 == 0) {
        return true;
      }
    }
    return false;
  }
}
