"
I say how Yjs for Pharo is loaded.

Without a group, what reads, changes and writes documents is loaded, and what the inspector shows of them. The groups are:

- `Core`: the documents and the shared types.
- `Tools`: the panes of the inspector.
- `Network`: the client and the server, with the WebSockets of Zinc.
- `Examples`: a text that is edited in a window and in a web page.
- `Tests`: the tests of `Core` and `Tools`. `NetworkTests` has those of `Network` and `Examples`.
- `Judge`: the comparison with the Yjs of npm, which needs Node.
"
Class {
	#name : 'BaselineOfYjs',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfYjs',
	#package : 'BaselineOfYjs'
}

{ #category : 'baselines' }
BaselineOfYjs >> baseline: spec [

	<baseline>
	spec for: #common do: [
			self packages: spec.
			self testPackages: spec.
			spec
				group: 'default' with: #( 'Core' 'Tools' );
				group: 'Core' with: #( 'Yjs-Core' );
				group: 'Tools' with: #( 'Yjs-Tools' );
				group: 'Network' with: #( 'Yjs-WebSocket' );
				group: 'Examples' with: #( 'Yjs-Examples' );
				group: 'Tests' with: #( 'Yjs-Tests' 'Yjs-Tools-Tests' );
				group: 'NetworkTests' with: #( 'Yjs-WebSocket-Tests' 'Yjs-Examples-Tests' );
				group: 'Judge' with: #( 'Yjs-Judge' ) ]
]

{ #category : 'accessing' }
BaselineOfYjs >> commitOfZinc [
	"The WebSockets of Zinc are not in an image of Pharo, but the rest of Zinc is. So only their package is loaded, always the same one."

	^ 'f9fc6be8ad4f393fe314c3685ac16b4213864a02'
]

{ #category : 'baselines' }
BaselineOfYjs >> packages: spec [

	spec
		package: 'Yjs-Core';
		package: 'Yjs-Tools' with: [ spec requires: #( 'Yjs-Core' ) ];
		package: 'Yjs-Network' with: [ spec requires: #( 'Yjs-Core' ) ];
		package: 'Yjs-WebSocket' with: [ spec requires: #( 'Yjs-Network' 'Zinc-WebSocket-Core' ) ];
		package: 'Zinc-WebSocket-Core' with: [ spec repository: 'github://svenvc/zinc:' , self commitOfZinc , '/repository' ];
		package: 'Yjs-Examples' with: [ spec requires: #( 'Yjs-WebSocket' ) ]
]

{ #category : 'baselines' }
BaselineOfYjs >> testPackages: spec [

	spec
		package: 'Yjs-Tests' with: [ spec requires: #( 'Yjs-Core' ) ];
		package: 'Yjs-Tools-Tests' with: [ spec requires: #( 'Yjs-Tools' ) ];
		package: 'Yjs-Network-Tests' with: [ spec requires: #( 'Yjs-Network' 'Yjs-Tests' ) ];
		package: 'Yjs-WebSocket-Tests' with: [ spec requires: #( 'Yjs-WebSocket' 'Yjs-Network-Tests' ) ];
		package: 'Yjs-Examples-Tests' with: [ spec requires: #( 'Yjs-Examples' ) ];
		package: 'Yjs-Judge' with: [ spec requires: #( 'Yjs-WebSocket' ) ]
]
