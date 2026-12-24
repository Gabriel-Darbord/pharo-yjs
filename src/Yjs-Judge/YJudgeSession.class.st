"
I let two copies of a document type at the same time through a server: one in this image, with a YClient, and one in Node, with the unmodified `y-websocket`. I cut their connections now and then, and they connect again.

Several images can take part, each with a session of its own on the same server and the same name. `writers` is the number of all the copies then. In the end each session waits until every copy has said that it is done, and answers what its own ones hold, which must be the same in every image:

```smalltalk
(YJudgeSession url: 'ws://127.0.0.1:1234' name: 'shared' seed: 1 on: (YJudge port: 4000))
	writers: 4;
	runFor: 10 minutes
```

"
Class {
	#name : 'YJudgeSession',
	#superclass : 'Object',
	#instVars : [
		'url',
		'name',
		'judge',
		'random',
		'program',
		'copies',
		'writers',
		'pause',
		'counts',
		'history'
	],
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'instance creation' }
YJudgeSession class >> url: aString name: aName seed: anInteger on: aJudge [

	^ self new
		  setUrl: aString
		  name: aName
		  seed: anInteger
		  judge: aJudge
]

{ #category : 'running' }
YJudgeSession >> ask: aString of: aCopy [

	counts add: aString.
	^ aCopy do: aString with: Dictionary new
]

{ #category : 'running' }
YJudgeSession >> change: aCopy [

	counts add: 'change'.
	aCopy do: 'change' with: {
			('operations' -> { program operation }).
			('origin' -> nil) } asDictionary
]

{ #category : 'private' }
YJudgeSession >> contentsOf: aCopy [

	| state |
	state := self ask: 'state' of: aCopy.
	^ #( 'content' 'xml' 'vector' 'snapshot' 'snapshotV2' ) collect: [ :each | state at: each ]
]

{ #category : 'accessing' }
YJudgeSession >> counts [
	"Answer how often each thing was done."

	^ counts
]

{ #category : 'running' }
YJudgeSession >> finish [
	"A copy that is synchronised has given the server all that it has. So its word that it is done comes after its last change."

	self note: 'finish'.
	copies do: [ :each | self ask: 'restore' of: each ].
	self wait: 'to be connected' until: [ copies allSatisfy: [ :each | self ask: 'isSynced' of: each ] ].
	self wait: 'for the last word of all' until: [
			self sayLastWord.
			self noteWhatWasHeard.
			copies allSatisfy: [ :each | (self lastWordsIn: each) >= writers ] ].
	self sayLastWord.
	self wait: 'to be the same' until: [ (copies collect: [ :each | self contentsOf: each ] as: Set) size = 1 ].
	^ self stateAfterRest
]

{ #category : 'private' }
YJudgeSession >> lastWord [

	^ 'I am done'
]

{ #category : 'private' }
YJudgeSession >> lastWordsIn: aCopy [

	^ (YJsonReader valueFrom: (self ask: 'heard' of: aCopy)) count: [ :each | each last = self lastWord ]
]

{ #category : 'running' }
YJudgeSession >> let: aCopy say: aString [

	counts add: 'say'.
	aCopy do: 'say' with: { ('value' -> aString) } asDictionary
]

{ #category : 'private' }
YJudgeSession >> note: aString [
	"Remember what happened near the end, for the message of a failure."

	(history isNotEmpty and: [ history last value = aString ]) ifFalse: [ history add: DateAndTime now asString -> aString ].
	history size > 60 ifTrue: [ history removeFirst ]
]

{ #category : 'private' }
YJudgeSession >> noteWhatWasHeard [

	self note: (String streamContents: [ :stream |
				 copies do: [ :each |
						 stream
							 print: (self ask: 'isSynced' of: each);
							 space;
							 nextPutAll: (self ask: 'heard' of: each);
							 space ] ])
]

{ #category : 'running' }
YJudgeSession >> open [

	judge call: {
			('do' -> 'reset').
			('copies' -> { {
				 ('client' -> YDocument newClientId).
				 ('gc' -> true) } asDictionary }) } asDictionary.
	copies := {
		          (YJudgeCopy client: YDocument newClientId gc: true).
		          (YJudgeNodeCopy on: judge index: 0) }.
	copies do: [ :each |
			each do: 'connect' with: {
					('url' -> url).
					('name' -> name) } asDictionary ]
]

{ #category : 'accessing' }
YJudgeSession >> pause: anInteger [
	"Set the greatest number of milliseconds between two steps."

	pause := anInteger
]

{ #category : 'running' }
YJudgeSession >> runFor: aDuration [
	"Type and cut for this long, let everything arrive, and answer the state in which all the copies are."

	| end |
	self open.
	end := DateAndTime now + aDuration.
	^ [
		  [ DateAndTime now < end ] whileTrue: [
				  self step.
				  (random below: pause) milliSeconds wait ].
		  self finish ] ensure: [ copies do: [ :each | self ask: 'leave' of: each ] ]
]

{ #category : 'running' }
YJudgeSession >> sayLastWord [
	"A copy whose connection was cut forgets what the others said, and hears it only when they say it again. So I say it until I have heard everybody, and once more for those who came back last."

	copies do: [ :each | self let: each say: self lastWord ]
]

{ #category : 'initialization' }
YJudgeSession >> setUrl: aString name: aName seed: anInteger judge: aJudge [

	url := aString.
	name := aName.
	judge := aJudge.
	random := YJudgeRandom seed: anInteger.
	program := YJudgeProgram seed: anInteger on: aJudge.
	writers := 2.
	pause := 10.
	counts := Bag new.
	history := OrderedCollection new
]

{ #category : 'running' }
YJudgeSession >> stateAfterRest [
	"The others may still wait for their own copies, so nobody leaves at once, and nothing may change any more."

	| state |
	state := self contentsOf: copies first.
	5 seconds wait.
	copies do: [ :each | YJudgeDifference check: (self contentsOf: each) against: state for: 'The end of the session' ].
	^ state
]

{ #category : 'running' }
YJudgeSession >> step [
	"After about five changes a new step of the undo manager begins, as it does when a user pauses. Otherwise each undo takes back all that was ever written, and the document doubles with each redo."

	| copy chance |
	copy := random oneOf: copies.
	chance := random below: 1000.
	chance < 750 ifTrue: [ ^ self change: copy ].
	chance < 900 ifTrue: [ ^ self ask: 'stop' of: copy ].
	chance < 940 ifTrue: [ ^ self ask: 'undo' of: copy ].
	chance < 960 ifTrue: [ ^ self ask: 'redo' of: copy ].
	chance < 985 ifTrue: [ ^ self let: copy say: program string ].
	self note: (copies indexOf: copy) printString , ' ' , chance printString.
	chance < 990 ifTrue: [ ^ self ask: 'cut' of: copy ].
	chance < 995 ifTrue: [ ^ self ask: 'disconnect' of: copy ].
	self ask: 'restore' of: copy
]

{ #category : 'private' }
YJudgeSession >> wait: aString until: aBlock [

	| deadline |
	deadline := DateAndTime now + 2 minutes.
	[ aBlock value ] whileFalse: [
			DateAndTime now > deadline ifTrue: [ YJudgeDifference signal: 'The copies waited too long ' , aString , self whatWasHeard ].
			100 milliSeconds wait ]
]

{ #category : 'private' }
YJudgeSession >> whatWasHeard [
	"Answer for each of my copies whether it is synchronised, and what it knows of the others, over time."

	self noteWhatWasHeard.
	^ String streamContents: [ :stream |
			  history do: [ :each |
					  stream
						  cr;
						  nextPutAll: each key;
						  space;
						  nextPutAll: each value ] ]
]

{ #category : 'accessing' }
YJudgeSession >> writers: anInteger [
	"Set how many copies type in all the sessions together."

	writers := anInteger
]
