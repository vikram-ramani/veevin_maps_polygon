import 'package:veevin_maps_polygon/point.dart';
import 'package:veevin_maps_polygon/pol_bound_seg.dart';
import 'package:veevin_maps_polygon/pol_int_point.dart';
import 'package:veevin_maps_polygon/pol_point.dart';
import 'package:veevin_maps_polygon/polygon.dart';

class VPolBinary {
  double precision = 0.000000001;
  late VPolygon pA, pB;
  late VPolygon pDiff, pUn;

  /// Boundary rings for `A - B`; hole rings have opposite winding.
  List<VPolygon> pDiffPolygons = [];
  List<VPolygon> pUnPolygons = [];

  VPolBinary({double myPrecision = 0.000000001}) {
    setPrecision(myPrecision);
  }

  VPolBinary.runInit(
    List<({double lat, double lng})> pointsLatLngA,
    List<({double lat, double lng})> pointsLatLngB, {
    double myPrecision = 0.000000001,
  }) {
    setPrecision(myPrecision);
    runInit(pointsLatLngA, pointsLatLngB);
  }

  void setPrecision(double myPrecision) {
    precision = myPrecision;
  }

  void runInit(
    List<({double lat, double lng})> pointsLatLngA,
    List<({double lat, double lng})> pointsLatLngB,
  ) {
    pA = VPolygon();
    pB = VPolygon();
    pA.loadPolygon(pointsLatLngA);
    pB.loadPolygon(pointsLatLngB);
    pDiff = VPolygon();
    pUn = VPolygon();
    pDiffPolygons = [];
    pUnPolygons = [];
    polygonGetIntersectionPoints();
  }

  void polygonGetIntersectionPoints() {
    for (final point in pA.points) {
      point.next.iPoints.clear();
    }
    for (final point in pB.points) {
      point.next.iPoints.clear();
    }
    for (int i = 0; i < pA.points.length; i++) {
      final aEdge = pA.points[i].next;
      for (int j = 0; j < pB.points.length; j++) {
        final bEdge = pB.points[j].next;
        VPolIntPoint.getIntersectionPoint(aEdge, bEdge, myPrecision: precision);
      }
    }
  }

  //pA -pB
  // get difference polygon
  void polygonDifference() {
    final mainSegments = <VPolBoundSeg>[
      ...getBoundarySegments(
        pA,
        pB,
        keepInside: false,
        includeOnBoundary: false,
      ),
    ];
    /*
    print('seg main');
    for (var seg in mainSegments) {
      seg.printValue();
    }
    */

    final insideSegments = <VPolBoundSeg>[
      ...getBoundarySegments(pB, pA, keepInside: true, reverse: true),
    ];
    /*
    print('seg other before');
    for (var seg in insideSegments) {
      seg.printValue();
    }
    */

    final boundSegments = <VPolBoundSeg>[
      ...getBoundarySegments(
        pB,
        pA,
        keepInside: true,
        onlyOnBoundary: true,
        reverse: true,
      ),
    ];
    /*
    print('seg other after');
    for (var seg in boundSegments) {
      seg.printValue();
    }
    */
    final segments = <VPolBoundSeg>[...mainSegments, ...insideSegments];

    pDiffPolygons = traceBoundaryRings(
      segments,
      boundSegments: boundSegments,
      operation: 'difference',
    );
    pDiff = pDiffPolygons.isEmpty ? VPolygon() : pDiffPolygons.first;
  }

  List<VPolBoundSeg> getBoundarySegments(
    VPolygon polygon,
    VPolygon other, {
    required bool keepInside,
    bool reverse = false,
    bool includeOnBoundary = true,
    bool onlyOnBoundary = false,
  }) {
    final segments = <VPolBoundSeg>[];
    for (final point in polygon.points) {
      final edge = point.next;
      final start = (lat: edge.start.lat, lng: edge.start.lng);
      final end = (lat: edge.end.lat, lng: edge.end.lng);
      final splitPoints =
          <({double lat, double lng})>[
            start,
            for (final intersection in edge.iPoints)
              if (intersection.isInside &&
                  !VPoint.samePoint((
                    lat: intersection.lat,
                    lng: intersection.lng,
                  ), start) &&
                  !VPoint.samePoint((
                    lat: intersection.lat,
                    lng: intersection.lng,
                  ), end))
                (lat: intersection.lat, lng: intersection.lng),
            end,
          ]..sort(
            (a, b) => VPoint.getDistSquare(
              start,
              a,
            ).compareTo(VPoint.getDistSquare(start, b)),
          );

      final orderedPoints = <({double lat, double lng})>[];
      for (final splitPoint in splitPoints) {
        if (orderedPoints.isEmpty ||
            !VPoint.samePoint(
              orderedPoints.last,
              splitPoint,
              myPrecision: precision,
            )) {
          orderedPoints.add(splitPoint);
        }
      }

      for (int i = 0; i < orderedPoints.length - 1; i++) {
        final segmentStart = orderedPoints[i];
        final segmentEnd = orderedPoints[i + 1];
        final midpoint = (
          lat: (segmentStart.lat + segmentEnd.lat) / 2,
          lng: (segmentStart.lng + segmentEnd.lng) / 2,
        );
        final isInside = other.isPointInsideOrOnEdgePolygonVV(midpoint);

        if (keepInside) {
          if (onlyOnBoundary) {
            if (isInside == -1 || isInside == 1) {
              continue;
            }
          } else if (isInside != 1) {
            continue;
          }
        } else {
          if (isInside == 1 || (!includeOnBoundary && isInside == 0)) {
            continue;
          }
        }

        segments.add(
          reverse
              ? VPolBoundSeg.fromNamedRec(
                  segmentEnd,
                  segmentStart,
                  myPrecision: precision,
                )
              : VPolBoundSeg.fromNamedRec(
                  segmentStart,
                  segmentEnd,
                  myPrecision: precision,
                ),
        );
      }
    }
    return segments;
  }

  List<VPolygon> traceBoundaryRings(
    List<VPolBoundSeg> segmentsOne, {
    List<VPolBoundSeg>? boundSegments = null,
    required String operation,
  }) {
    if (boundSegments == null) {
      boundSegments = [];
    }
    final polygons = <VPolygon>[];
    if (segmentsOne.length == 0) {
      return polygons;
    }
    List<List<VPolBoundSeg>> allSegmentList = getMaxLists(segmentsOne);

    for (var segList in allSegmentList) {
      if (segList.last.end.isSame(segList.first.start)) {
        polygons.add(getPolygonFromSegs(segList));
      } else {
        var newPolySegList = getPolygonsFromList(segList, boundSegments);
        polygons.add(getPolygonFromSegs(newPolySegList));
      }
    }
    return polygons;
  }

  VPolygon getPolygonFromSegs(List<VPolBoundSeg> segments) {
    List<({double lat, double lng})> points = [];
    for (var seg in segments) {
      points.add(seg.start.toLatLngRec());
    }
    return VPolygon.fromLatLngRec(points);
  }

  List<VPolBoundSeg> getPolygonsFromList(
    List<VPolBoundSeg> segmentList,
    List<VPolBoundSeg> boundSegments,
  ) {
    final usedBoundSegments = List<bool>.filled(boundSegments.length, false);
    for (int j = 0; j < boundSegments.length; j++) {
      if (usedBoundSegments[j]) continue;
      for (int i = 0; i < boundSegments.length; i++) {
        if (!usedBoundSegments[i]) {
          if (segmentList.last.end.isSame(boundSegments[i].start)) {
            segmentList.add(boundSegments[i]);
            usedBoundSegments[i] = true;
          }
        }
      }
      List<VPolBoundSeg> listPre = [];
      List<VPolBoundSeg> segListNew = <VPolBoundSeg>[...segmentList];
      for (int i = boundSegments.length - 1; i >= 0; i--) {
        if (!usedBoundSegments[i]) {
          if (segListNew.first.start.isSame(boundSegments[i].end)) {
            segListNew.insert(0, boundSegments[i]);
            listPre.insert(0, boundSegments[i]);
            usedBoundSegments[i] = true;
          }
        }
      }
      segmentList = <VPolBoundSeg>[...segmentList, ...listPre];
    }
    return segmentList;
  }

  List<List<VPolBoundSeg>> getMaxLists(List<VPolBoundSeg> segments) {
    final usedSegments = List<bool>.filled(segments.length, false);
    List<List<VPolBoundSeg>> allSegmentList = [];
    for (int i = 0; i < segments.length; i++) {
      List<VPolBoundSeg> segmentList = [];
      if (usedSegments[i]) continue;
      segmentList.add(segments[i]);
      usedSegments[i] = true;
      for (int j = 0; j < segments.length; j++) {
        if (!usedSegments[j]) {
          if (segmentList.last.end.isSame(segments[j].start)) {
            segmentList.add(segments[j]);
            usedSegments[j] = true;
          }
        }
      }
      List<VPolBoundSeg> listPre = List.empty(growable: true);
      List<VPolBoundSeg> segListNew = <VPolBoundSeg>[...segmentList];
      for (int j = segments.length - 1; j >= 0; j--) {
        if (!usedSegments[j]) {
          if (segListNew.first.start.isSame(segments[j].end)) {
            if (listPre.isEmpty) {
              listPre.add(segments[j]);
            } else {
              listPre.insert(0, segments[j]);
            }
            segListNew.insert(0, segments[j]);
            usedSegments[j] = true;
          }
        }
      }

      segmentList = <VPolBoundSeg>[...segmentList, ...listPre];
      print(usedSegments);
      print('longlist');
      for (int i = 0; i < segmentList.length; i++) {
        segmentList[i].printValue();
      }
      allSegmentList.add(segmentList);
      print('longlistend');
    }
    return allSegmentList;
  }

  VPolygon _polygonFromRing(List<({double lat, double lng})> ring) {
    final polygon = VPolygon()..pointsLatLng = List.of(ring);
    for (final coordinate in ring) {
      polygon.points.add(
        VPolPoint()
          ..lat = coordinate.lat
          ..lng = coordinate.lng,
      );
    }
    polygon.populateEdges();
    return polygon;
  }

  // pA + pB
  // Get the union polygon boundaries, including separate rings when disjoint.
  void polygonUnion() {
    final segments = _normalizeUnionSegments(<VPolBoundSeg>[
      ...getBoundarySegments(pA, pB, keepInside: false),
      ...getBoundarySegments(pB, pA, keepInside: false),
    ]);
    pUnPolygons = traceBoundaryRings(segments, operation: 'union');
    pUn = pUnPolygons.isEmpty ? VPolygon() : pUnPolygons.first;
  }

  List<VPolBoundSeg> _normalizeUnionSegments(List<VPolBoundSeg> segments) {
    final normalized = <VPolBoundSeg>[];
    for (final segment in segments) {
      var oppositeIndex = -1;
      for (int i = 0; i < normalized.length; i++) {
        if (VPoint.samePoint(
              normalized[i].start.toLatLngRec(),
              segment.end.toLatLngRec(),
              myPrecision: precision,
            ) &&
            VPoint.samePoint(
              normalized[i].end.toLatLngRec(),
              segment.start.toLatLngRec(),
              myPrecision: precision,
            )) {
          oppositeIndex = i;
          break;
        }
      }
      if (oppositeIndex != -1) {
        normalized.removeAt(oppositeIndex);
        continue;
      }

      final duplicate = normalized.any(
        (candidate) =>
            VPoint.samePoint(
              candidate.start.toLatLngRec(),
              segment.start.toLatLngRec(),
              myPrecision: precision,
            ) &&
            VPoint.samePoint(
              candidate.end.toLatLngRec(),
              segment.end.toLatLngRec(),
              myPrecision: precision,
            ),
      );
      if (!duplicate) {
        normalized.add(segment);
      }
    }
    return normalized;
  }
}
