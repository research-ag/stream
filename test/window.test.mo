import AsyncMethodTester "mo:async-test";
import Result "mo:core/Result";
import StreamSender "../src/StreamSender";
import Base "sender.base";

// Shrinking the window below the number of chunks in flight keeps the sender busy
do {
  let mock = AsyncMethodTester.ReleaseTester<StreamSender.ControlMessage>(false, "send", null);

  func sendChunkMessage(_ : StreamSender.ChunkMessage<?Text>) : async* StreamSender.ControlMessage {
    mock.call_result(await* mock.call());
  };

  let sender = StreamSender.StreamSender<Text, ?Text>(sendChunkMessage, Base.create(1));
  sender.setWindowSize(2);

  Result.assertOk(sender.push("a"));
  Result.assertOk(sender.push("a"));
  Result.assertOk(sender.push("a"));

  let r0 = async await* sender.sendChunk();
  await* mock.wait(0, #called);
  let r1 = async await* sender.sendChunk();
  await* mock.wait(1, #called);
  assert sender.busyLevel() == 2;
  assert sender.status() == #busy;

  sender.setWindowSize(1);
  assert sender.status() == #busy;
  assert sender.isBusy();
  assert not sender.isReady();
  try {
    await* sender.sendChunk();
    assert false;
  } catch (_) {};
  assert sender.busyLevel() == 2;
  assert sender.sent() == 2;

  // one response comes back, still at the (reduced) limit
  mock.release(0, ?#ok);
  await r0;
  assert sender.busyLevel() == 1;
  assert sender.status() == #busy;

  // last response comes back, sender becomes ready again
  mock.release(1, ?#ok);
  await r1;
  assert sender.busyLevel() == 0;
  assert sender.status() == #ready;
};
