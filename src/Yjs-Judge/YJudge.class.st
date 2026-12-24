"
I am a connection to the judge: a Node process with the unmodified Yjs, which `judge/judge.mjs` in the repository starts. It does on its copies of a document what I tell it.

```smalltalk
(YJudge port: 4000) call: { 'do' -> 'versions' } asDictionary
```
"
Class {
	#name : 'YJudge',
	#superclass : 'Object',
	#instVars : [
		'stream'
	],
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'instance creation' }
YJudge class >> port: anInteger [

	^ self new connectTo: anInteger
]

{ #category : 'calling' }
YJudge >> call: aDictionary [
	"Answer the result of one command. An error there is an error here."

	^ (self callAll: { aDictionary }) first
]

{ #category : 'calling' }
YJudge >> callAll: aCollection [

	| results |
	stream
		nextPutAll: (YJsonWriter stringFrom: aCollection asArray) utf8Encoded;
		nextPut: 10;
		flush.
	results := YJsonReader valueFrom: (stream upTo: 10 limit: nil) utf8Decoded.
	results do: [ :each |
			(each isDictionary and: [ each includesKey: 'error' ]) ifTrue: [
				YJudgeDifference signal: 'The judge failed: ' , (each at: 'stack') ] ].
	^ results
]

{ #category : 'calling' }
YJudge >> close [

	stream close
]

{ #category : 'initialization' }
YJudge >> connectTo: anInteger [

	stream := SocketStream openConnectionToHost: (SocketAddress fromDottedString: '127.0.0.1') port: anInteger timeout: 10.
	stream
		binary;
		timeout: 600
]
