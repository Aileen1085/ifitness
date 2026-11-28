// Positions are measured on the 392 × 280 keyframes for the redrawn exercises.
typedef MovementMarker = (int x, int y, int radiusX, int radiusY);
typedef MarkerPose = (int x, int y, double midpoint, int direction);
typedef MovementMarkers = ({
  List<MovementMarker> start,
  List<MovementMarker> finish,
  MarkerPose pose,
});

const movementMarkers = <String, MovementMarkers>{
  'face-pull': (
    start: [(120, 73, 8, 9)],
    finish: [(126, 67, 8, 9), (167, 62, 7, 6)],
    pose: (131, 110, 0.625, -1),
  ),
  'reverse-pec-deck': (
    start: [(177, 115, 10, 7), (213, 115, 10, 7)],
    finish: [(174, 115, 11, 8), (215, 115, 11, 8)],
    pose: (84, 120, 0.735, 1),
  ),
  'bird-dog': (
    start: [(185, 109, 17, 8), (163, 128, 12, 9)],
    finish: [(198, 117, 19, 8), (165, 128, 12, 8)],
    pose: (362, 139, 0.765, 1),
  ),
  'figure-four-stretch': (
    start: [(213, 186, 15, 13)],
    finish: [(218, 194, 20, 14)],
    pose: (255, 185, 0.637, -1),
  ),
  'lat-pulldown-narrow': (
    start: [(224, 153, 8, 18), (245, 153, 5, 13)],
    finish: [(228, 151, 9, 18), (253, 152, 4, 13)],
    pose: (213, 105, 0.933, -1),
  ),
  'underhand-pulldown': (
    start: [(209, 166, 6, 16), (240, 163, 5, 14)],
    finish: [(207, 167, 7, 14), (239, 165, 6, 14)],
    pose: (151, 121, 0.706, 1),
  ),
  'dead-bug': (
    start: [(206, 170, 15, 13)],
    finish: [(209, 173, 18, 11)],
    pose: (237, 142, 0.649, -1),
  ),
  'db-rdl': (
    start: [(177, 137, 10, 16), (179, 173, 7, 12)],
    finish: [(149, 132, 10, 13), (165, 151, 8, 15)],
    pose: (174, 33, 0.553, -1),
  ),
  'goblet-squat': (
    start: [(200, 168, 10, 16), (225, 168, 9, 15)],
    finish: [(168, 190, 14, 13), (222, 185, 14, 11)],
    pose: (174, 175, 0.624, 1),
  ),
  'side-plank': (
    start: [(119, 176, 16, 16)],
    finish: [(115, 156, 16, 15)],
    pose: (83, 170, 0.618, -1),
  ),
  'plank': (
    start: [(237, 145, 21, 10)],
    finish: [(232, 144, 21, 11)],
    pose: (178, 168, 0.631, -1),
  ),
  'reverse-lunge': (
    start: [(190, 154, 9, 12), (209, 156, 7, 12)],
    finish: [(236, 179, 17, 8), (180, 186, 8, 11)],
    pose: (230, 206, 0.649, 1),
  ),
  'machine-chest': (
    start: [],
    finish: [(195, 83, 13, 8)],
    pose: (125, 117, 0.694, -1),
  ),
  'cross-body-shoulder-stretch': (
    start: [(166, 69, 8, 10)],
    finish: [],
    pose: (217, 92, 0.896, 1),
  ),
  'doorway-pec-stretch': (
    start: [(216, 70, 10, 7)],
    finish: [],
    pose: (214, 249, 0.786, -1),
  ),
  'overhead-triceps-stretch': (
    start: [(168, 46, 7, 19)],
    finish: [],
    pose: (217, 51, 0.925, 1),
  ),
  'standing-quad-stretch': (
    start: [(172, 158, 7, 15)],
    finish: [],
    pose: (171, 96, 0.614, -1),
  ),
  'supine-hamstring-stretch': (
    start: [(203, 176, 9, 14)],
    finish: [],
    pose: (259, 49, 0.753, 1),
  ),
  'wrist-flexor-stretch': (
    start: [(219, 134, 22, 6)],
    finish: [],
    pose: (190, 160, 0.671, 1),
  ),
  'lat-pulldown': (
    start: [(193, 146, 6, 14), (222, 146, 6, 14)],
    finish: [(178, 147, 6, 14), (207, 147, 6, 14)],
    pose: (182, 158, 0.653, 1),
  ),
};
