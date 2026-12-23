import 'package:veevin_maps_polygon/pol_bound_seg.dart';
import 'package:veevin_maps_polygon/pol_point.dart';

import 'pol_int_point.dart';

class VPolEdge {
  double precision = 0.000000001;
  late VPolPoint start, end;
  List<VPolIntPoint> iPoints = [];
  VPolEdge({myPrecision = 0.000000001});
  VPolEdge.fromPoints(this.start, this.end, {myPrecision = 0.000000001}) {
    setPrecision(myPrecision);
  }

  void setPrecision(double myPrecision) {
    precision = myPrecision;
  }

  VPolBoundSeg getSegment() {
    return VPolBoundSeg(start, end);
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
}
