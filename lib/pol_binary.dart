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
}
