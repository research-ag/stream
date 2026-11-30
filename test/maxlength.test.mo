import StreamReceiver "../src/StreamReceiver";

// Lowering maxLength below the current length must not trap
do {
  let receiver = StreamReceiver.StreamReceiver<Text>(func(_, _) = true, null);

  assert receiver.onChunk((0, #chunk(["a", "b", "c"]))) == #ok;
  assert receiver.length() == 3;

  receiver.setMaxLength(?2);
  assert receiver.onChunk((3, #chunk(["d"]))) == #stop 0;
  assert receiver.onChunk((3, #ping)) == #ok;
  assert receiver.onChunk((3, #chunk([]))) == #ok;
  assert receiver.length() == 3;

  // raising the limit again allows to continue
  receiver.setMaxLength(?4);
  assert receiver.onChunk((3, #chunk(["d", "e"]))) == #stop 1;
  assert receiver.length() == 4;
};

// maxLength exactly reached
do {
  let receiver = StreamReceiver.StreamReceiver<Text>(func(_, _) = true, null);
  receiver.setMaxLength(?2);
  assert receiver.onChunk((0, #chunk(["a", "b"]))) == #ok;
  assert receiver.onChunk((2, #chunk(["c"]))) == #stop 0;
  assert receiver.length() == 2;
};
