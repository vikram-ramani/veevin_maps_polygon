import 'package:veevin_maps_polygon/point.dart';
import 'package:veevin_maps_polygon/pol_binary.dart';
import 'package:veevin_maps_polygon/pol_bound_seg.dart';
import 'package:veevin_maps_polygon/polygon.dart';

class VPolBinaryBoundV extends VPolBinary {
  double precision = 0.000000001;
  //pA -pB
  // get difference polygon
  void polygonDifference() {
    final outsidePaths = <List<VPolBoundSeg>>[
      ...getBoundaryPaths(pA, pB, keepInside: false, includeOnBoundary: false),
    ];
    /*
    print('seg main');
    for (var seg in mainSegments) {
      seg.printValue();
    }
    */

    final insidePaths = <List<VPolBoundSeg>>[
      ...getBoundaryPaths(pB, pA, keepInside: true, reverse: true),
    ];
    /*
    print('seg other before');
    for (var seg in insideSegments) {
      seg.printValue();
    }
    */

    final boundPaths = <List<VPolBoundSeg>>[
      ...getBoundaryPaths(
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
    //final segments = <VPolBoundSeg>[...mainSegments, ...insideSegments];

    pDiffPolygons = getPolygonsFromBoundaryPaths(
      outsidePaths,
      insidePaths,
      boundPaths,
    );
    pDiff = pDiffPolygons.isEmpty ? VPolygon() : pDiffPolygons.first;
  }

  // pA + pB
  // Get the union polygon boundaries, including separate rings when disjoint.
  void polygonUnion() {
    final pathsA = <List<VPolBoundSeg>>[
      ...getBoundaryPaths(pA, pB, keepInside: false),
    ];

    final pathsB = <List<VPolBoundSeg>>[
      ...getBoundaryPaths(pB, pA, keepInside: false),
    ];
    pUnPolygons = getPolygonsFromBoundaryPaths(
      pathsA,
      pathsB,
      List.empty(growable: true),
    );
    pUn = pUnPolygons.isEmpty ? VPolygon() : pUnPolygons.first;
  }

  /*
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
*/
  List<List<VPolBoundSeg>> getBoundaryPaths(
    VPolygon polygon,
    VPolygon other, {
    required bool keepInside,
    bool reverse = false,
    bool includeOnBoundary = true,
    bool onlyOnBoundary = false,
  }) {
    List<List<VPolBoundSeg>> paths = List.empty(growable: true);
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

        VPolBoundSeg seg = reverse
            ? VPolBoundSeg.fromNamedRec(
                segmentEnd,
                segmentStart,
                myPrecision: precision,
              )
            : VPolBoundSeg.fromNamedRec(
                segmentStart,
                segmentEnd,
                myPrecision: precision,
              );
        addToBoundaryPaths(paths, seg);
      }
    }
    return paths;
  }

  void addToBoundaryPaths(List<List<VPolBoundSeg>> paths, VPolBoundSeg seg) {
    ({int pathIndex, bool addToEnd}) pathContainer = getMatchingPath(
      paths,
      seg,
    );
    if (pathContainer.pathIndex == -1) {
      List<VPolBoundSeg> newPath = List.empty(growable: true);
      newPath.add(seg);
      paths.add(newPath);
    } else {
      var currentPath = paths[pathContainer.pathIndex];
      if (pathContainer.addToEnd) {
        currentPath.add(seg);
      } else {
        currentPath.insert(0, seg);
      }
    }
  }

  ({int pathIndex, bool addToEnd}) getMatchingPath(
    List<List<VPolBoundSeg>> paths,
    VPolBoundSeg seg,
  ) {
    if (paths.isEmpty) {
      return (pathIndex: -1, addToEnd: true);
    }

    for (int pathIndex = 0; pathIndex < paths.length; pathIndex++) {
      var pathEnd = paths[pathIndex].last;
      var pathStart = paths[pathIndex].first;

      if (pathEnd.end.isSame(seg.start)) {
        return (pathIndex: pathIndex, addToEnd: true);
      }

      if (pathStart.start.isSame(seg.end)) {
        return (pathIndex: pathIndex, addToEnd: false);
      }
    }
    return (pathIndex: -1, addToEnd: true);
  }

  List<VPolygon> getPolygonsFromBoundaryPaths(
    List<List<VPolBoundSeg>> outsidePaths,
    List<List<VPolBoundSeg>> insidePaths,
    List<List<VPolBoundSeg>> boundaryPaths,
  ) {
    var firstJoin = joinBoundaryInOutPaths(outsidePaths, insidePaths);
    var secondJoin = joinInsideBoundPaths(
      List.empty(growable: true),
      firstJoin.currentPaths,
      firstJoin.unUsedInside,
      boundaryPaths,
    );
    return secondJoin.polygons;
  }

  ({
    List<List<VPolBoundSeg>> currentPaths,
    List<List<VPolBoundSeg>> unUsedInside,
  })
  joinBoundaryInOutPaths(
    List<List<VPolBoundSeg>> pathsOutside,
    List<List<VPolBoundSeg>> pathsInside,
  ) {
    List<bool> usedOutside = List<bool>.filled(pathsOutside.length, false);
    List<bool> usedInside = List<bool>.filled(pathsInside.length, false);
    List<List<VPolBoundSeg>> prevJoinedPaths = List.empty(growable: true);
    for (
      int outsideIndex = 0;
      outsideIndex < pathsOutside.length;
      outsideIndex++
    ) {
      usedOutside[outsideIndex] = true;
      List<VPolBoundSeg> currentPath = <VPolBoundSeg>[
        ...pathsOutside[outsideIndex],
      ];
      for (
        int insideIndex = 0;
        insideIndex < pathsInside.length;
        insideIndex++
      ) {
        //add to end
        if (pathsOutside[outsideIndex].last.end.isSame(
          pathsInside[insideIndex].first.start,
        )) {
          usedInside[insideIndex] = true;
          currentPath = <VPolBoundSeg>[
            ...currentPath,
            ...pathsInside[insideIndex],
          ];
        }
        if (pathsOutside[outsideIndex].first.start.isSame(
          pathsInside[insideIndex].last.end,
        )) {
          usedInside[insideIndex] = true;
          currentPath = <VPolBoundSeg>[
            ...pathsInside[insideIndex],
            ...currentPath,
          ];
        }
      }
      prevJoinedPaths.add(currentPath);
    }
    List<List<VPolBoundSeg>> pathsUnusedInside = List.empty(growable: true);
    for (int insideIndex = 0; insideIndex < pathsInside.length; insideIndex++) {
      if (!usedInside[insideIndex]) {
        pathsUnusedInside.add(pathsInside[insideIndex]);
      }
    }
    return (currentPaths: prevJoinedPaths, unUsedInside: pathsUnusedInside);
  }

  ({
    List<VPolygon> polygons,
    List<List<VPolBoundSeg>> currentPaths,
    List<List<VPolBoundSeg>> unUsedInside,
    List<List<VPolBoundSeg>> unUsedBoundary,
  })
  joinInsideBoundPaths(
    List<VPolygon> polygons,
    List<List<VPolBoundSeg>> currentPaths,
    List<List<VPolBoundSeg>> insidePaths,
    List<List<VPolBoundSeg>> boundaryPaths,
  ) {
    if (insidePaths.isEmpty && currentPaths.isEmpty) {
      return (
        polygons: polygons,
        currentPaths: List.empty(),
        unUsedInside: List.empty(),
        unUsedBoundary: boundaryPaths,
      );
    }
    var polyPath1 = getPolygonsFromPath(currentPaths);
    currentPaths = polyPath1.currentPaths;
    polygons.addAll(polyPath1.polygons);
    if (insidePaths.isEmpty && currentPaths.isEmpty) {
      return (
        polygons: polygons,
        currentPaths: List.empty(),
        unUsedInside: List.empty(),
        unUsedBoundary: boundaryPaths,
      );
    }
    var firstJoin = joinBoundaryInOutPaths(currentPaths, boundaryPaths);

    currentPaths = firstJoin.currentPaths;
    boundaryPaths = firstJoin.unUsedInside;

    polyPath1 = getPolygonsFromPath(currentPaths);
    polygons.addAll(polyPath1.polygons);
    if (insidePaths.isEmpty && currentPaths.isEmpty) {
      return (
        polygons: polygons,
        currentPaths: List.empty(),
        unUsedInside: List.empty(),
        unUsedBoundary: boundaryPaths,
      );
    }

    var secondJoin = joinBoundaryInOutPaths(currentPaths, insidePaths);
    currentPaths = secondJoin.currentPaths;
    insidePaths = secondJoin.unUsedInside;

    polyPath1 = getPolygonsFromPath(currentPaths);
    polygons.addAll(polyPath1.polygons);
    if (insidePaths.isEmpty && currentPaths.isEmpty) {
      return (
        polygons: polygons,
        currentPaths: List.empty(),
        unUsedInside: List.empty(),
        unUsedBoundary: boundaryPaths,
      );
    }

    return joinInsideBoundPaths(
      polygons,
      currentPaths,
      insidePaths,
      boundaryPaths,
    );
  }

  ({List<VPolygon> polygons, List<List<VPolBoundSeg>> currentPaths})
  getPolygonsFromPath(List<List<VPolBoundSeg>> currentPaths) {
    List<VPolygon> polygons = List.empty(growable: true);
    List<List<VPolBoundSeg>> currentPaths1 = List.empty(growable: true);
    for (var path in currentPaths) {
      if (path.last.end.isSame(path.first.start)) {
        VPolygon polygon = VPolygon.getPolFromBoundSegList(path);
        polygons.add(polygon);
      } else {
        currentPaths1.add(path);
      }
    }
    return (polygons: polygons, currentPaths: currentPaths1);
  }
}
