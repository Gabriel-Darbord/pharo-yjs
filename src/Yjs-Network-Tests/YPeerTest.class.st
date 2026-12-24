"
I test the messages of y-protocols without a network. The bytes are those that y-protocols 1.0.7 writes.
"
Class {
	#name : 'YPeerTest',
	#superclass : 'TestCase',
	#category : 'Yjs-Network-Tests',
	#package : 'Yjs-Network-Tests'
}

{ #category : 'tests' }
YPeerTest >> testMessages [

	| document awareness peer sent |
	document := YDocument new.
	document clientId: 1.
	awareness := YAwareness on: document.
	sent := OrderedCollection new.
	peer := YPeer on: document awareness: awareness sending: [ :bytes | sent add: bytes ].
	(document getText: 't') add: 'a'.
	peer sendStateVector.
	peer receive: #[ 0 0 1 0 ].
	peer receive: #[ 3 ].
	peer sendDenial: 'no'.
	self assert: sent asArray equals: {
			#[ 0 0 3 1 1 1 ].
			#[ 0 1 11 1 1 1 0 4 1 1 116 1 97 0 ].
			#[ 1 6 1 1 0 2 123 125 ].
			#[ 2 0 2 110 111 ] }
]

{ #category : 'tests' }
YPeerTest >> testOriginIsThePeer [

	| document peer origin |
	document := YDocument new.
	peer := YPeer on: document sending: [ :bytes |  ].
	document whenUpdatedDo: [ :event | origin := event origin ].
	peer receive: #[ 0 2 11 1 1 1 0 4 1 1 116 1 97 0 ].
	self assert: origin identicalTo: peer
]

{ #category : 'tests' }
YPeerTest >> testStatesWithoutAwareness [

	| peer |
	peer := YPeer on: YDocument new sending: [ :bytes | self fail ].
	peer receive: #[ 1 6 1 1 0 2 123 125 ].
	peer receive: #[ 3 ]
]

{ #category : 'tests' }
YPeerTest >> testSynced [

	| here there left right |
	here := YDocument new.
	there := YDocument new.
	(here getArray: 'list') add: 1.
	(there getArray: 'list') add: 2.
	left := YPeer on: here sending: [ :bytes | right receive: bytes ].
	right := YPeer on: there sending: [ :bytes | left receive: bytes ].
	left sendStateVector.
	self assert: left isSynced.
	self deny: right isSynced.
	right sendStateVector.
	self assert: right isSynced.
	self assert: here asPlainValue printString equals: there asPlainValue printString.
	self assert: (here getArray: 'list') size equals: 2
]

{ #category : 'tests' }
YPeerTest >> testUnknownMessages [

	| peer |
	peer := YPeer on: YDocument new sending: [ :bytes | self fail ].
	peer receive: #[ 9 1 2 3 ].
	self should: [ peer receive: #[ 0 3 0 ] ] raise: YDecodeError.
	self should: [ peer receive: #[  ] ] raise: YDecodeError.
	self should: [ peer receive: #[ 0 2 5 1 ] ] raise: YDecodeError
]
