import 'package:veevin_maps_polygon/point.dart';
import 'package:veevin_maps_polygon/pol_edge.dart';
import 'package:veevin_maps_polygon/pol_point.dart';

class VPolBoundSeg {
  double precision = 0.000000001;
  late VPoint start;
  late VPoint end;

  VPolBoundSeg(this.start, this.end, {myPrecision = 0.000000001}) {
    setPrecision(myPrecision);
  }

  VPolBoundSeg.fromNamedRec(
    ({double lat, double lng}) startValue,
    ({double lat, double lng}) endValue, {
    myPrecision = 0.000000001,
  }) {
    start = VPoint.initFromLatLngRec(startValue, myPrecision: myPrecision);
    end = VPoint.initFromLatLngRec(endValue, myPrecision: myPrecision);
    setPrecision(myPrecision);
  }

  void setPrecision(double myPrecision) {
    precision = myPrecision;
  }

  bool isSameSeg(VPolBoundSeg seg) {
    if (seg.start.isSame(start) && seg.end.isSame(end) ||
        seg.start.isSame(end) && seg.end.isSame(start)) {
      return true;
    }
    return false;
  }

  bool isSameEdge(VPolEdge edg) {
    if (edg.start.isSame(start) && edg.end.isSame(end) ||
        edg.start.isSame(end) && edg.end.isSame(start)) {
      return true;
    }
    return false;
  }

  VPolEdge getPolygonEdge() {
    return VPolEdge.fromPoints(start as VPolPoint, end as VPolPoint);
  }

  void printValue() {
    //print('start lat:${start.lat}, lng:${start.lng}');
    //print('end lat:${end.lat} lng:${end.lng}');
  }
}
